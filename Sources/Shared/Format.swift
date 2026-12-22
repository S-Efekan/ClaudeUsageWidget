import Foundation

/// Turkish number, date and name formatting for the widget.
enum Format {
    private static let locale = Locale(identifier: "tr_TR")

    private static func number(_ value: Double, digits: Int) -> String {
        let f = NumberFormatter()
        f.locale = locale
        f.numberStyle = .decimal
        f.minimumFractionDigits = digits
        f.maximumFractionDigits = digits
        return f.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// 2.854.512.322 -> "2,85 Mr", 152.400.000 -> "152 M", 9.800 -> "9,8 B"
    static func tokens(_ n: Int) -> String {
        let v = Double(n)
        switch v {
        case 1e9...: return number(v / 1e9, digits: 2) + " Mr"
        case 1e8..<1e9: return number(v / 1e6, digits: 0) + " M"
        case 1e6..<1e8: return number(v / 1e6, digits: 1) + " M"
        case 1e3..<1e6: return number(v / 1e3, digits: 1) + " B"
        default: return number(v, digits: 0)
        }
    }

    /// 1306.52 -> "$1.307", 44.1 -> "$44,10"
    static func dollars(_ v: Double) -> String {
        "$" + number(v, digits: v >= 100 ? 0 : 2)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        if minutes >= 60 * 24 { return "\(minutes / 1440) g \(minutes % 1440 / 60) sa" }
        if minutes >= 60 { return "\(minutes / 60) sa \(minutes % 60) dk" }
        return "\(minutes) dk"
    }

    static let monthShort = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]

    static func time(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = locale
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    /// "claude-opus-5-5" -> "Opus 5.5", "claude-haiku-4-5-20251001" -> "Haiku 4.5"
    static func model(_ id: String) -> String {
        var parts = id.split(separator: "-").map(String.init)
        if parts.first == "claude" { parts.removeFirst() }
        guard let family = parts.first else { return id }
        let version = parts.dropFirst().filter { $0.count < 8 && Int($0) != nil }
        return ([family.prefix(1).uppercased() + family.dropFirst()] + (version.isEmpty ? [] : [version.joined(separator: ".")]))
            .joined(separator: " ")
    }
}
