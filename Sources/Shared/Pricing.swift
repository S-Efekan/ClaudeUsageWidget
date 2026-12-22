import Foundation

/// Claude API list prices in USD per million tokens (platform.claude.com/docs/en/about-claude/pricing, checked 2026-12-19).
/// Cache writes cost 1.25x input for 5 minutes and 2x for 1 hour.
enum Pricing {
    private struct Rate { let input: Double; let output: Double; let read: Double }

    // Longest prefix wins, so "claude-opus-5-5" is matched before "claude-opus-5".
    private static let rates: [(prefix: String, rate: Rate)] = [
        ("claude-fable-5-2", Rate(input: 8, output: 40, read: 0.20)),
        ("claude-mythos-5-2", Rate(input: 8, output: 40, read: 0.20)),
        ("claude-fable-5-1", Rate(input: 10, output: 50, read: 0.25)),
        ("claude-mythos-5-1", Rate(input: 10, output: 50, read: 0.25)),
        ("claude-fable-5", Rate(input: 10, output: 50, read: 1.00)),
        ("claude-opus-5-5", Rate(input: 4, output: 20, read: 0.20)),
        ("claude-opus-5", Rate(input: 5, output: 25, read: 0.50)),
        ("claude-opus-4", Rate(input: 5, output: 25, read: 0.50)),
        ("claude-sonnet-5-5", Rate(input: 2, output: 10, read: 0.10)),
        ("claude-sonnet-5", Rate(input: 2, output: 10, read: 0.20)),
        ("claude-sonnet-4", Rate(input: 3, output: 15, read: 0.30)),
        ("claude-haiku-4-5", Rate(input: 1, output: 5, read: 0.10)),
    ].sorted { $0.prefix.count > $1.prefix.count }

    /// Dollar cost of one response; nil when the model has no known price.
    static func cost(of r: UsageRecord) -> Double? {
        let rate: Rate
        if r.model.hasPrefix("claude-haiku-5-5") {
            // Haiku 5.5 has two rate cards, chosen by prompt length.
            rate = r.promptTokens > 100_000
                ? Rate(input: 0.50, output: 2.50, read: 0.05)
                : Rate(input: 0.10, output: 0.50, read: 0.01)
        } else if let match = rates.first(where: { r.model.hasPrefix($0.prefix) }) {
            rate = match.rate
        } else {
            return nil
        }
        let dollars = Double(r.input) * rate.input
            + Double(r.output) * rate.output
            + Double(r.write5m) * rate.input * 1.25
            + Double(r.write1h) * rate.input * 2
            + Double(r.read) * rate.read
        return dollars / 1_000_000
    }
}
