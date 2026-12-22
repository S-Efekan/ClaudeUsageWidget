import Foundation

struct Quartiles: Codable {
    let p25: Int
    let p50: Int
    let p75: Int
}

/// Everything the widget shows, for the last `months` months up to today (local time).
/// The app computes it and saves it as JSON; the widget only reads it.
struct UsageStats: Codable {
    let updated: Date
    let start: Date                 // first day of the range
    let today: Date
    let gridStart: Date             // the Sunday the first grid column begins on
    let weeks: Int
    let days: [Date: Int]           // tokens per local start of day
    let quartiles: Quartiles?

    let totalTokens: Int
    let totalCost: Double
    let monthCost: Double
    let favoriteModel: String?
    let sessions: Int
    let longestSession: TimeInterval
    let currentStreak: Int
    let longestStreak: Int
    let activeDays: Int
    let totalDays: Int
    let peakHour: Int?

    static func make(from records: [UsageRecord], months: Int = 4, now: Date = Date()) -> UsageStats {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let today = calendar.startOfDay(for: now)
        let start = calendar.date(byAdding: .month, value: -months, to: today)!
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: today))!

        var days: [Date: Int] = [:]
        var tokensByModel: [String: Int] = [:]
        var sessionTimes: [String: [Double]] = [:]
        var hourCounts = [Int](repeating: 0, count: 24)
        var totalTokens = 0
        var totalCost = 0.0
        var monthCost = 0.0

        for r in records {
            let date = Date(timeIntervalSince1970: r.time)
            guard date >= start else { continue }
            let day = calendar.startOfDay(for: date)
            let cost = Pricing.cost(of: r) ?? 0   // models without a known price count as $0

            days[day, default: 0] += r.totalTokens
            tokensByModel[r.model, default: 0] += r.totalTokens
            hourCounts[calendar.component(.hour, from: date)] += 1
            totalTokens += r.totalTokens
            totalCost += cost
            if date >= monthStart { monthCost += cost }

            sessionTimes[r.session, default: []].append(r.time)
        }

        // Grid: columns are weeks starting on Sunday, like the original /stats screen.
        let weekday = calendar.component(.weekday, from: start) // 1 = Sunday
        let gridStart = calendar.date(byAdding: .day, value: -(weekday - 1), to: start)!
        let spanDays = calendar.dateComponents([.day], from: gridStart, to: today).day ?? 0
        let weeks = spanDays / 7 + 1

        // Same intensity rule as /stats: quartiles of the active days.
        let active = days.values.filter { $0 > 0 }.sorted()
        let quartiles = active.isEmpty ? nil : Quartiles(
            p25: active[Int(Double(active.count) * 0.25)],
            p50: active[Int(Double(active.count) * 0.50)],
            p75: active[Int(Double(active.count) * 0.75)]
        )

        // Streaks over the range; the current one may end today or yesterday.
        let totalDays = (calendar.dateComponents([.day], from: start, to: today).day ?? 0) + 1
        var longest = 0, run = 0
        for offset in 0..<totalDays {
            let day = calendar.date(byAdding: .day, value: offset, to: start)!
            run = days[day, default: 0] > 0 ? run + 1 : 0
            longest = max(longest, run)
        }
        var current = 0
        var cursor = days[today, default: 0] > 0 ? today : calendar.date(byAdding: .day, value: -1, to: today)!
        while cursor >= start, days[cursor, default: 0] > 0 {
            current += 1
            cursor = calendar.date(byAdding: .day, value: -1, to: cursor)!
        }

        let peak = hourCounts.max() ?? 0
        return UsageStats(
            updated: now,
            start: start, today: today, gridStart: gridStart, weeks: weeks,
            days: days, quartiles: quartiles,
            totalTokens: totalTokens, totalCost: totalCost, monthCost: monthCost,
            favoriteModel: tokensByModel.max { $0.value < $1.value }?.key,
            sessions: sessionTimes.count,
            longestSession: sessionTimes.values.map(activeTime).max() ?? 0,
            currentStreak: current, longestStreak: longest,
            activeDays: active.count, totalDays: totalDays,
            peakHour: peak > 0 ? hourCounts.firstIndex(of: peak) : nil
        )
    }

    /// Time actually spent in a session: gaps longer than 30 minutes are breaks,
    /// so a session resumed days later does not count the days in between.
    private static func activeTime(_ times: [Double]) -> TimeInterval {
        let sorted = times.sorted()
        return zip(sorted, sorted.dropFirst()).reduce(0) { total, pair in
            let gap = pair.1 - pair.0
            return gap <= 30 * 60 ? total + gap : total
        }
    }

    /// 0 = no activity, 1...4 = quartile, same as the original screen.
    func level(for day: Date) -> Int {
        let tokens = days[day, default: 0]
        guard tokens > 0, let q = quartiles else { return 0 }
        if tokens >= q.p75 { return 4 }
        if tokens >= q.p50 { return 3 }
        if tokens >= q.p25 { return 2 }
        return 1
    }
}
