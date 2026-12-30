import SwiftUI

/// A goal's number on drums, and beside them how far it has come. Turn a digit
/// up or down, or tap anywhere on it to type. A swipe still scrolls the page.
struct NumberStrip: View {
    var ask: Ask
    var row: Board.Row
    var home: HomeModel?
    var type: () -> Void

    /// Points to a unit.
    private static let unit: CGFloat = 40

    var body: some View {
        HStack(spacing: 18) {
            // Its shadow may be wider than it is.
            Color.clear.frame(width: Drums(ask.dial).span * Self.unit, height: 1.5 * Self.unit)
                .overlay { FlipDrums(dial: ask.dial, unit: Self.unit, isShared: true, set: { home?.give(ask, $0) }, tap: type) }
            LevelMarks(reach: row.reach, began: row.began)
                .frame(height: 18)
                .motion(Motion.roll, value: row.reach)
        }
        .contentShape(.rect)
        .onTapGesture(perform: type)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ask.title)
        .accessibilityValue(ask.dial.short)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Sets the number")
        .accessibilityAction(.default, type)
    }
}

/// How far a number has come, in small marks like the level of a tape deck.
/// Those today added are orange.
struct LevelMarks: View, Animatable {
    /// 0 to 1, now and as the day began.
    var reach: Double
    var began: Double

    @Environment(\.palette) private var palette

    /// From one mark to the next, and how thick one is.
    private static let pitch = 6.5, thick = 2.5

    var animatableData: Double {
        get { reach }
        set { reach = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let count = max(Int((size.width - Self.thick) / Self.pitch) + 1, 2), pitch = (size.width - Self.thick) / Double(count - 1)
            let lit = Self.lit(reach, of: count), before = Self.lit(min(began, reach), of: count)
            for i in 0..<count {
                let mark = CGRect(x: Double(i) * pitch, y: 0, width: Self.thick, height: size.height)
                let color = i < before ? palette.ink.opacity(0.8) : i < lit ? palette.flag : palette.ink.opacity(0.17)
                context.fill(Path(roundedRect: mark, cornerRadius: Self.thick / 2), with: .color(color))
            }
        }
        .accessibilityHidden(true)
    }

    /// One as soon as there is anything, and the last only when it is there.
    nonisolated static func lit(_ reach: Double, of count: Int) -> Int {
        if reach <= 0 { return 0 }
        return reach >= 1 ? count : min(max(Int((reach * Double(count)).rounded()), 1), count - 1)
    }
}
