import SwiftUI

/// What you want, today's step toward it, and its instrument.
struct HomePanel: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat
    var open: () -> Void
    var type: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            words
            InstrumentTouch(ask: ask, home: home, unit: unit, type: type)
                .frame(height: 2.3 * unit)
                .motion(Motion.quick, value: ask.id)
            Groove(share: ask.dial.progress, width: ask.dial.instrument.span * unit)
            foot.frame(minHeight: 54)
        }
    }

    private var words: some View {
        Button(action: open) {
            VStack(spacing: 3) {
                Text(ask.goalTitle).font(.face(.small)).foregroundStyle(palette.quiet)
                    .opacity(home.note == nil && !home.isListening ? 1 : 0)
                HStack(alignment: .firstTextBaseline, spacing: 9) {
                    if ask.isDone, home.note == nil, !home.isListening { Image(systemName: "checkmark").font(.face(.step)).fontWeight(.bold) }
                    Text(title).contentTransition(.opacity)
                }
                .font(.face(.title))
                .minimumScaleFactor(0.7)
            }
            .multilineTextAlignment(.center)
            .lineLimit(3)
            .padding(.horizontal, Metrics.margin)
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .bottom)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .motion(Motion.quick, value: title)
        .accessibilityHint("Opens the goal")
    }

    private var title: String {
        if home.isListening { return home.ear.words.isEmpty ? "Listening" : home.ear.words }
        return home.note ?? ask.title
    }

    @ViewBuilder private var foot: some View {
        if let guess = home.guess, guess.goalID == ask.goalID, home.draft(for: ask) == nil {
            Button(guess.yes(Store.goal(guess.goalID)?.climb), action: home.agree).buttonStyle(.smallFlag)
        } else if let draft = home.draft(for: ask) {
            Button("Set \(ask.dial.at(draft).text)\(home.heard(for: ask)?.forDay ?? "")") { home.set(ask) }.buttonStyle(.smallFlag)
        } else {
            Text(ask.dial.caption)
                .font(.face(.body)).foregroundStyle(palette.quiet)
                .monospacedDigit()
                .contentTransition(.numericText())
                .motion(Motion.quick, value: ask.dial.caption)
                .id(ask.id)
                .transition(.opacity)
                .accessibilityHidden(true)
        }
    }
}

/// How much of the whole goal is behind you.
struct Groove: View {
    var share: Double
    var width: CGFloat

    @Environment(\.palette) private var palette

    var body: some View {
        Capsule().fill(palette.ink.opacity(0.13))
            .overlay(alignment: .leading) {
                Capsule().fill(palette.flag).frame(width: max(share > 0 ? 3 : 0, width * min(share, 1)))
            }
            .frame(width: width, height: 3)
            .motion(Motion.roll, value: share)
            .motion(Motion.quick, value: width)
            // Only its length moves, never where it is.
            .geometryGroup()
            .accessibilityElement()
            .accessibilityLabel("Of the whole goal")
            .accessibilityValue(share.formatted(.percent.precision(.fractionLength(0))))
    }
}
