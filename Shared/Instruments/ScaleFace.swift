import SwiftUI

/// A printed tape turning behind a window, and a needle that stays where it is.
struct ScaleFace: View, Animatable {
    var value: Double
    var unit: CGFloat
    /// Where it stood this morning. From there to the needle is yours.
    var morning: Double?

    @Environment(\.colorScheme) private var scheme

    /// How far apart two whole numbers are printed.
    static let whole = 1.0

    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let bench = Bench(unit: unit, middle: CGPoint(x: size.width / 2, y: size.height / 2))
            let plain = Enamel.plain(scheme)
            bench.well("scale", in: context)
            bench.part("scale", in: context) { roller in
                roller.fill(Path(bench.frame()), with: .color(plain.body))
                let isYours = morning.map { abs($0 - value) > 0.001 } ?? false
                if isYours, let morning { roller.fill(trail(from: morning, on: bench), with: .color(Enamel.yours.body)) }
                roller.fill(lines(on: bench), with: .color(plain.ink))
                roller.fill(numbers(on: bench), with: .color(plain.ink))
                // Baked standing off the tape, down to just above the numbers.
                roller.fill(Path(roundedRect: bench.rect(0, 0.346, 0.038, 0.7), cornerRadius: 0.014 * unit),
                            with: .color(isYours ? Enamel.yours.body : plain.ink))
            }
        }
        .benched(unit, height: 1.6)
        .accessibilityHidden(true)
    }

    /// From where it stood, along the lines, to the needle.
    private func trail(from morning: Double, on bench: Bench) -> Path {
        let far = min(max((morning - value) * Self.whole, -2.4), 2.4)
        var path = Path()
        bench.rule(on: .tape, along: far / 2, from: 0.5, long: -0.18, thick: abs(far), into: &path)
        return path
    }

    private func lines(on bench: Bench) -> Path {
        var path = Path()
        for tenth in Int((value - 2.4) * 10)...Int((value + 2.4) * 10) where tenth >= 0 {
            let long = tenth.isMultiple(of: 10) ? 0.30 : tenth.isMultiple(of: 5) ? 0.215 : 0.13
            bench.rule(on: .tape, along: (Double(tenth) / 10 - value) * Self.whole, from: 0.45, long: -long,
                       thick: tenth.isMultiple(of: 10) ? 0.014 : 0.009, into: &path)
        }
        return path
    }

    private func numbers(on bench: Bench) -> Path {
        var path = Path()
        for number in Int(value.rounded()) - 3...Int(value.rounded()) + 3 where number >= 0 {
            bench.print(.of("\(number)"), em: 0.33, on: .tape, along: (Double(number) - value) * Self.whole, across: -0.18, into: &path)
        }
        return path
    }
}
