import SwiftUI

/// Look of Claude Code's old /stats screen.
enum Style {
    static let claude = Color(red: 0xDA / 255, green: 0x77 / 255, blue: 0x56 / 255)   // the /stats colour
    static let background = Color(white: 0.08)
    static let muted = Color.white.opacity(0.45)
    static let text = Color.white.opacity(0.85)

    static func fill(level: Int) -> Color {
        [Color.clear, claude.opacity(0.28), claude.opacity(0.5), claude.opacity(0.75), claude][level]
    }

    static func mono(_ size: CGFloat) -> Font { .system(size: size, design: .monospaced) }
}

struct Header: View {
    let stats: UsageStats
    var showTotals = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("✻ Claude Code").foregroundColor(Style.claude).fontWeight(.semibold)
            Spacer(minLength: 8)
            if showTotals {
                Text("\(Format.tokens(stats.totalTokens)) · \(Format.dollars(stats.totalCost))")
                    .foregroundColor(Style.text)
            }
        }
    }
}

/// Weeks as columns, Sunday to Saturday as rows, with month and weekday labels.
struct Heatmap: View {
    let stats: UsageStats
    var cell: CGFloat = 11
    var gap: CGFloat = 3
    var labelSize: CGFloat = 9
    var showLegend = true
    private let calendar = Calendar.current
    private var dayLabelWidth: CGFloat { labelSize * 2.9 }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            monthLabels
            HStack(alignment: .top, spacing: gap) {
                VStack(alignment: .leading, spacing: gap) {
                    ForEach(0..<7, id: \.self) { row in
                        // Label Mon, Wed, Fri like the original.
                        Text([1: "Pzt", 3: "Çar", 5: "Cum"][row] ?? " ")
                            .font(Style.mono(labelSize))
                            .foregroundColor(Style.muted)
                            .frame(width: dayLabelWidth, height: cell, alignment: .leading)
                    }
                }
                ForEach(0..<stats.weeks, id: \.self) { week in
                    VStack(spacing: gap) {
                        ForEach(0..<7, id: \.self) { row in square(for: date(week: week, row: row)) }
                    }
                }
            }
            if showLegend {
                HStack(spacing: gap) {
                    Text("Az").padding(.trailing, 2)
                    ForEach(1...4, id: \.self) { level in
                        RoundedRectangle(cornerRadius: cell * 0.23).fill(Style.fill(level: level))
                            .frame(width: cell, height: cell)
                    }
                    Text("Çok").padding(.leading, 2)
                }
                .font(Style.mono(labelSize))
                .foregroundColor(Style.muted)
                .padding(.leading, dayLabelWidth + gap)
                .padding(.top, 2)
            }
        }
    }

    private func date(week: Int, row: Int) -> Date {
        calendar.date(byAdding: .day, value: week * 7 + row, to: stats.gridStart)!
    }

    @ViewBuilder private func square(for day: Date) -> some View {
        let level = stats.level(for: day)
        ZStack {
            if day > stats.today || day < stats.start {
                Color.clear
            } else if level == 0 {
                Circle().fill(Color.white.opacity(0.18)).frame(width: cell * 0.23, height: cell * 0.23)
            } else {
                RoundedRectangle(cornerRadius: cell * 0.23).fill(Style.fill(level: level))
            }
        }
        .frame(width: cell, height: cell)
    }

    /// Month names above the first week that starts in that month; drops labels that would overlap.
    private var monthLabels: some View {
        let step = cell + gap
        var labels: [(week: Int, name: String)] = []
        var lastMonth = -1
        for week in 0..<stats.weeks {
            let month = calendar.component(.month, from: date(week: week, row: 0))
            if month != lastMonth {
                if let previous = labels.last, week - previous.week < 3 { labels.removeLast() }
                labels.append((week, Format.monthShort[month - 1]))
                lastMonth = month
            }
        }
        return ZStack(alignment: .topLeading) {
            Color.clear.frame(height: labelSize + 2)
            ForEach(labels, id: \.week) { label in
                Text(label.name)
                    .font(Style.mono(labelSize))
                    .foregroundColor(Style.muted)
                    .offset(x: dayLabelWidth + gap + CGFloat(label.week) * step)
            }
        }
    }
}

/// The two-column stats under the heatmap, with labels short enough for a large widget.
struct StatsTable: View {
    let stats: UsageStats

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 4) {
            row("Model", stats.favoriteModel.map(Format.model) ?? "–",
                "Token", Format.tokens(stats.totalTokens))
            row("Oturum", "\(stats.sessions)",
                "En uzun", Format.duration(stats.longestSession))
            row("Seri", "\(stats.currentStreak) gün",
                "Rekor seri", "\(stats.longestStreak) gün")
            row("Aktif gün", "\(stats.activeDays)/\(stats.totalDays)",
                "Yoğun saat", stats.peakHour.map { String(format: "%02d-%02d", $0, ($0 + 1) % 24) } ?? "–")
            row("API", Format.dollars(stats.totalCost),
                "Bu ay", Format.dollars(stats.monthCost))
        }
    }

    private func row(_ l1: String, _ v1: String, _ l2: String, _ v2: String) -> some View {
        GridRow {
            Text(l1 + ":").foregroundColor(Style.muted)
            Text(v1).foregroundColor(Style.claude).padding(.trailing, 6)
            Text(l2 + ":").foregroundColor(Style.muted)
            Text(v2).foregroundColor(Style.claude)
        }
    }
}
