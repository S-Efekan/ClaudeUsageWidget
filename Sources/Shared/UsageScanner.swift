import Foundation

/// One API response, as Claude Code logged it in ~/.claude/projects/**/*.jsonl.
struct UsageRecord: Codable {
    var key: String        // message id + request id, used to drop duplicates
    var time: Double       // seconds since 1970
    var model: String
    var session: String
    var input: Int
    var output: Int
    var write5m: Int
    var write1h: Int
    var read: Int

    var totalTokens: Int { input + output + write5m + write1h + read }
    var promptTokens: Int { input + write5m + write1h + read }

    mutating func mergeMax(_ other: UsageRecord) {
        input = max(input, other.input)
        output = max(output, other.output)
        write5m = max(write5m, other.write5m)
        write1h = max(write1h, other.write1h)
        read = max(read, other.read)
    }
}

/// Reads every transcript once and keeps per-file results on disk,
/// so later refreshes only re-read files that changed.
final class UsageScanner {
    private struct CachedFile: Codable {
        var modified: Double
        var size: Int
        var records: [UsageRecord]
    }

    private let root: URL
    private let cacheURL: URL
    private var cache: [String: CachedFile] = [:]
    private static let cacheVersion = 1

    init() {
        let home = SnapshotStore.realHome
        root = home.appendingPathComponent(".claude/projects")
        let support = SnapshotStore.folder
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        cacheURL = support.appendingPathComponent("cache-v\(Self.cacheVersion).json")
        if let data = try? Data(contentsOf: cacheURL),
           let saved = try? JSONDecoder().decode([String: CachedFile].self, from: data) {
            cache = saved
        }
    }

    /// All records, duplicates merged (the same response can be logged more than once).
    func scan() -> [UsageRecord] {
        var seenPaths = Set<String>()
        var changed = false
        let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey])
        while let url = files?.nextObject() as? URL {
            guard url.pathExtension == "jsonl" else { continue }
            let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            let modified = values?.contentModificationDate?.timeIntervalSince1970 ?? 0
            let size = values?.fileSize ?? 0
            seenPaths.insert(url.path)
            if let hit = cache[url.path], hit.modified == modified, hit.size == size { continue }
            cache[url.path] = CachedFile(modified: modified, size: size, records: Self.parse(url))
            changed = true
        }
        for path in cache.keys where !seenPaths.contains(path) {
            cache.removeValue(forKey: path)
            changed = true
        }
        if changed, let data = try? JSONEncoder().encode(cache) {
            try? data.write(to: cacheURL, options: .atomic)
        }

        var merged: [String: UsageRecord] = [:]
        for file in cache.values {
            for record in file.records {
                if var existing = merged[record.key] {
                    existing.mergeMax(record)
                    merged[record.key] = existing
                } else {
                    merged[record.key] = record
                }
            }
        }
        return Array(merged.values)
    }

    private static let marker = Data("\"usage\"".utf8)
    private static let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let isoPlain = ISO8601DateFormatter()

    private static func parse(_ url: URL) -> [UsageRecord] {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return [] }
        let sessionFromName = url.deletingPathExtension().lastPathComponent
        var records: [UsageRecord] = []
        for line in data.split(separator: 0x0A) where line.range(of: marker) != nil {
            guard let object = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
                  let message = object["message"] as? [String: Any],
                  let usage = message["usage"] as? [String: Any],
                  let stamp = object["timestamp"] as? String,
                  let date = isoFractional.date(from: stamp) ?? isoPlain.date(from: stamp),
                  let model = message["model"] as? String, model != "<synthetic>"
            else { continue }

            let messageID = message["id"] as? String
            let requestID = object["requestId"] as? String
            let key: String
            if messageID == nil && requestID == nil {
                key = (object["uuid"] as? String) ?? UUID().uuidString
            } else {
                key = "\(messageID ?? "")|\(requestID ?? "")"
            }

            let creation = usage["cache_creation"] as? [String: Any]
            let writeTotal = int(usage["cache_creation_input_tokens"])
            let write1h = int(creation?["ephemeral_1h_input_tokens"])
            records.append(UsageRecord(
                key: key,
                time: date.timeIntervalSince1970,
                model: model,
                session: (object["sessionId"] as? String) ?? sessionFromName,
                input: int(usage["input_tokens"]),
                output: int(usage["output_tokens"]),
                write5m: max(0, writeTotal - write1h),
                write1h: write1h,
                read: int(usage["cache_read_input_tokens"])
            ))
        }
        return records
    }

    private static func int(_ value: Any?) -> Int { (value as? NSNumber)?.intValue ?? 0 }
}
