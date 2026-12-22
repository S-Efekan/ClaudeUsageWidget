import WidgetKit
import SwiftUI

struct UsageEntry: TimelineEntry {
    let date: Date
    let stats: UsageStats?
}

/// Reads the snapshot the app writes; the app also asks WidgetKit to reload after each scan.
struct UsageProvider: TimelineProvider {
    func placeholder(in context: Context) -> UsageEntry { UsageEntry(date: Date(), stats: SnapshotStore.load()) }

    func getSnapshot(in context: Context, completion: @escaping (UsageEntry) -> Void) {
        completion(UsageEntry(date: Date(), stats: SnapshotStore.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<UsageEntry>) -> Void) {
        let entry = UsageEntry(date: Date(), stats: SnapshotStore.load())
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(15 * 60))))
    }
}

struct UsageWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: UsageEntry

    var body: some View {
        Group {
            if let stats = entry.stats {
                switch family {
                case .systemMedium: medium(stats)
                default: large(stats)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("✻ Claude Code").foregroundColor(Style.claude).fontWeight(.semibold)
                    Text("Veri yok. ClaudeUsage uygulaması çalışınca burada görünür.")
                        .foregroundColor(Style.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .containerBackground(Style.background, for: .widget)
    }

    private func medium(_ stats: UsageStats) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Header(stats: stats, showTotals: true)
            Heatmap(stats: stats, cell: 9, gap: 2.5, labelSize: 8, showLegend: false)
        }
        .font(Style.mono(10))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .overlay(alignment: .bottomTrailing) { StreakBadge(days: stats.currentStreak) }
    }

    private func large(_ stats: UsageStats) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Header(stats: stats)
            Heatmap(stats: stats, cell: 10, gap: 3, labelSize: 8.5)
            StatsTable(stats: stats)
            Spacer(minLength: 0)
            Text("Son 4 ay · güncellendi \(Format.time(stats.updated))")
                .foregroundColor(Style.muted)
        }
        .font(Style.mono(10))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

@main
struct ClaudeUsageWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ClaudeUsage", provider: UsageProvider()) { entry in
            UsageWidgetView(entry: entry)
        }
        .configurationDisplayName("Claude Kullanımı")
        .description("Claude Code token kullanımı ve API karşılığı, /stats tasarımıyla.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}
