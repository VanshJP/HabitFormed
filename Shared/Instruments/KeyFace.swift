import SwiftUI

/// One key, dished for a finger. It goes down, takes your colour as it lands,
/// and stays.
struct KeyFace: View, Animatable {
    /// 0 standing up, 1 down.
    var press: Double
    var unit: CGFloat

    @Environment(\.colorScheme) private var scheme

    /// How far down it was baked, from one end to the other.
    static let baked = [("up", 0.0), ("rest", 0.52), ("down", 1)]

    var animatableData: Double {
        get { press }
        set { press = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let bench = Bench(unit: unit, middle: CGPoint(x: size.width / 2, y: size.height / 2))
            let press = min(max(press, 0), 1), body = Enamel.pressed(press, scheme)
            for (name, share) in Self.between(press) {
                var context = context
                context.opacity = share
                context.drawLayer { bench.key("key-\(name)", body, in: $0) }
            }
        }
        .benched(unit, width: 2.2, height: 2.2)
        .accessibilityHidden(true)
    }

    /// The one it is on its way to, and over it what is left of the one it
    /// comes from.
    static func between(_ press: Double) -> [(String, Double)] {
        guard let next = baked.firstIndex(where: { press <= $0.1 }) else { return [("down", 1)] }
        guard next > 0, press < baked[next].1 else { return [(baked[next].0, 1)] }
        let (from, to) = (baked[next - 1], baked[next])
        return [(to.0, 1), (from.0, (to.1 - press) / (to.1 - from.1))]
    }
}
