import SwiftUI

/// Current streak in days next to a pixel flame in the /stats orange.
struct StreakBadge: View {
    let days: Int
    var pixel: CGFloat = 1.5

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            PixelFlame(pixel: pixel, lit: days > 0)
                .alignmentGuide(.firstTextBaseline) { $0[.bottom] }   // sit on the digit's baseline
            Text("\(days)")
                .font(Style.mono(10))   // same as the header's token / cost text
                .foregroundColor(days > 0 ? Style.claude : Style.muted)
        }
    }
}

/// A flame drawn from a fixed pixel grid: o = outer, m = middle, c = core.
struct PixelFlame: View {
    var pixel: CGFloat = 1.5
    var lit = true

    // At 1.5 pt a pixel the 7 rows stand about 1.5x as tall as a 10 pt digit.
    private static let rows = [
        "..o...",
        "..oo.o",
        ".oomoo",
        ".ommoo",
        "omccmo",
        "omccmo",
        ".oooo.",
    ]
    private static let litColors: [Character: Color] = [
        "o": Style.claude,
        "m": Color(red: 0xF2 / 255, green: 0xA2 / 255, blue: 0x7E / 255),
        "c": Color(red: 0xFD / 255, green: 0xDF / 255, blue: 0xC6 / 255),
    ]
    private static let unlitColors: [Character: Color] = [
        "o": Color.white.opacity(0.18),
        "m": Color.white.opacity(0.26),
        "c": Color.white.opacity(0.34),
    ]

    var body: some View {
        Canvas { context, _ in
            for (y, row) in Self.rows.enumerated() {
                for (x, char) in row.enumerated() {
                    guard let color = (lit ? Self.litColors : Self.unlitColors)[char] else { continue }
                    let rect = CGRect(x: CGFloat(x) * pixel, y: CGFloat(y) * pixel, width: pixel, height: pixel)
                    context.fill(Path(rect), with: .color(color))
                }
            }
        }
        .frame(width: CGFloat(Self.rows[0].count) * pixel, height: CGFloat(Self.rows.count) * pixel)
    }
}
