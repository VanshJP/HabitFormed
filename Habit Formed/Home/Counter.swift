import SwiftUI

/// What it all comes to: every step so far, and the days they were taken on.
/// It turns as a key goes down, and nothing here is pressed.
struct Counter: View {
    var year: Year
    var unit: CGFloat
    var hasDots: Bool

    @State private var roller = Roller()
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            // Its shadow may be wider than the page is.
            Color.clear.frame(height: 1.56 * unit)
                .overlay { RollingWheel(roller: roller, start: drums, unit: unit, grip: .none) }
                .onAppear { roller.set(drums) }
                .onChange(of: year.total) { roller.roll(to: drums) }
            Text(year.words)
                .font(.face(.small)).foregroundStyle(palette.quiet)
                .padding(.top, 5)
            if hasDots { YearDots(year: year, isBand: true).padding(.top, 11).accessibilityHidden(true) }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(year.total) \(year.words)")
        .accessibilityValue(year.added == 0 ? "" : "\(year.added) today")
    }

    private var drums: Drums { Drums(Double(year.total)).since(Drums(Double(year.total - year.added))) }
}

/// How much room the counter has once everything there is to do has its own.
struct Room {
    /// From the clock down to the foot.
    var height: CGFloat
    var width: CGFloat
    var keys: Int
    var hasScale: Bool

    /// From one key to the next.
    static let gap: CGFloat = 6
    /// Between the counter, the scale and the keys.
    static let part: CGFloat = 24
    /// Its few words, under a window.
    static let words: CGFloat = 25

    /// Points to a unit, for what is as wide as a key.
    var unit: CGFloat { width / 3.5 }
    private var dots: CGFloat { width * 7 / 53 + 11 }
    private var left: CGFloat {
        let scale = hasScale ? unit + Self.words + Self.part : 0
        return height - scale - CGFloat(keys) * (StepKey.height + Self.gap) - Self.part - Self.words
    }

    var hasDots: Bool { left - dots >= 0.44 * 1.56 * unit }
    /// As large as fits, with the top of what is under the keys in sight.
    var counter: CGFloat {
        let room = left - (hasDots ? dots : 0), peek = room - 50
        return unit * min(max((peek > 0.62 * 1.56 * unit ? peek : min(room, 0.62 * 1.56 * unit)) / (1.56 * unit), 0.44), 1)
    }
}
