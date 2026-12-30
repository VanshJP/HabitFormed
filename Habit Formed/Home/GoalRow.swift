import SwiftUI

/// A goal's name, over everything that is for it, and its number when that is
/// flipped. Tap the name for its page, and the number to set it.
struct GoalRow: View {
    var row: Board.Row
    var number: Ask?
    /// Before today, so there is nothing left to log.
    var isReached = false
    var open: () -> Void
    var type: (Ask) -> Void = { _ in }
    /// For what a finger has the scale at.
    var home: HomeModel?

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 4) {
            Button(action: open) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(row.title)
                        .font(.face(isReached ? .body : .step)).foregroundStyle(isReached ? palette.quiet : palette.ink)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if flipped == nil { standing }
                }
                .frame(minHeight: isReached ? 40 : 34)
                .contentShape(.rect.inset(by: -5))
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.title)
            .accessibilityValue(isReached ? "Done" : row.standing)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens the goal")
            if let flipped { NumberStrip(ask: flipped, row: row, home: home) { type(flipped) } }
        }
    }

    /// Its number, when it has drums of its own. A weight is on the scale.
    private var flipped: Ask? { number.flatMap { $0.dial.isWeighed || isReached ? nil : $0 } }

    @ViewBuilder private var standing: some View {
        if isReached {
            Image(systemName: "checkmark").font(.face(.tiny)).fontWeight(.bold).foregroundStyle(palette.quiet)
        } else if let number, number.dial.isWeighed {
            WeightNow(ask: number, home: home).font(.face(.body)).fontWeight(.semibold).foregroundStyle(palette.ink)
        } else {
            Text(row.standing)
                .font(.face(.small)).monospacedDigit().foregroundStyle(palette.quiet)
                .contentTransition(.numericText())
                .motion(Motion.quick, value: row.standing)
        }
    }
}
