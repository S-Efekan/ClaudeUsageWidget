import Foundation

/// The JSON file the app writes and the widget reads.
/// The widget is sandboxed, so its entitlements allow reading exactly this folder.
enum SnapshotStore {
    /// The user's real home folder; inside the sandbox NSHomeDirectory() points at the container instead.
    static var realHome: URL {
        if let dir = getpwuid(getuid())?.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir))
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    static var folder: URL { realHome.appendingPathComponent("Library/Application Support/ClaudeUsageWidget") }
    static var file: URL { folder.appendingPathComponent("snapshot.json") }

    static func save(_ stats: UsageStats) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try JSONEncoder().encode(stats).write(to: file, options: .atomic)
    }

    static func load() -> UsageStats? {
        guard let data = try? Data(contentsOf: file) else { return nil }
        return try? JSONDecoder().decode(UsageStats.self, from: data)
    }
}
