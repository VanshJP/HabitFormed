import SwiftUI

/// Seven keys in a row, one a day. A day that is done is down with its lamp lit,
/// in orange only when it is today's. Today's stands highest. A day with nothing
/// looks like a day still to come.
struct WeekFace: View, Animatable {
    /// 0 not yet, 1 done.
    var presses: Turns
    var letters: [String]
    var today: Int
    var unit: CGFloat

    @Environment(\.palette) private var palette
    @Environment(\.colorScheme) private var scheme

    init(_ week: WeekKeys, pressing: Int? = nil, unit: CGFloat) {
        presses = Turns(values: week.isDown.enumerated().map { $0 == pressing || $1 ? 1 : 0 })
        letters = week.letters
        today = week.today
        self.unit = unit
    }

    /// From the middle of one key to the next.
    static let pitch = 0.5

    var animatableData: Turns {
        get { presses }
        set { presses = newValue }
    }

    var body: some View {
        Canvas { context, size in
            let bench = Bench(unit: unit, middle: CGPoint(x: size.width / 2, y: size.height / 2 - 0.12 * unit))
            bench.well("week-rest", in: context)
            for (i, press) in presses.values.enumerated() { draw(i, press: min(max(press, 0), 1), on: bench, in: context) }
            for (i, letter) in letters.enumerated() {
                let text = Text(letter).font(.system(size: max(0.13 * unit, 8.5), weight: i == today ? .semibold : .medium))
                    .foregroundStyle(i == today ? palette.ink : palette.quiet)
                context.draw(text, at: bench(CGPoint(x: across(i), y: -0.8)))
            }
        }
        .benched(unit, height: 1.85)
        .accessibilityHidden(true)
    }

    /// The lamp of the wide key, small: a rim, the glass, and the light on it.
    private func lamp(at middle: CGPoint, lit: Double, isToday: Bool, in context: GraphicsContext) {
        func circle(_ size: Double, up: Double = 0) -> Path {
            Path(ellipseIn: CGRect(x: middle.x - size * unit / 2, y: middle.y - (size / 2 + up) * unit, width: size * unit, height: size * unit))
        }
        let glass = Color(white: scheme == .dark ? 0.16 : 0.68).mix(with: isToday ? Enamel.yours : Color(white: scheme == .dark ? 0.86 : 0.3), by: lit)
        if isToday, lit > 0 {
            context.fill(circle(0.4), with: .radialGradient(Gradient(colors: [Enamel.yours.opacity(0.4 * lit), Enamel.yours.opacity(0)]),
                                                          center: middle, startRadius: 0, endRadius: 0.2 * unit))
        }
        context.fill(circle(0.142), with: .color(.black.opacity(scheme == .dark ? 0.55 : 0.34)))
        context.fill(circle(0.112), with: .color(glass))
        context.fill(circle(0.07, up: 0.014), with: .color(.white.opacity(scheme == .dark ? 0.1 : 0.2)))
    }

    private func across(_ i: Int) -> Double { Double(i - 3) * Self.pitch }

    private func draw(_ i: Int, press: Double, on bench: Bench, in context: GraphicsContext) {
        // Only today's comes down from the top.
        let states = i == today ? KeyFace.between(press) : press < 1 ? [("rest", 1), ("down", press)] : [("down", 1)]
        for (name, share) in states where share > 0 {
            var context = context
            context.opacity = share
            // Baked in the middle, wherever today is, and taller than its well.
            let isUp = name == "up", moved = isUp ? across(i) : 0
            if isUp { context.draw(Image("week-shade"), in: bench.frame(across: moved)) }
            context.drawLayer { layer in
                var well = layer
                well.clip(to: Path(bench.rect(across(i), 0, Self.pitch, 1)))
                bench.well("week-\(name)", across: moved, in: well)
                layer.clip(to: Path(bench.rect(across(i), 0, Self.pitch, 1.2)))
                bench.part("week-\(name)", across: moved, in: layer) {
                    $0.fill(Path(bench.frame()), with: .color(Enamel.plain(scheme).body))
                    lamp(at: bench(CGPoint(x: across(i), y: isUp ? 0.31 : 0.27)), lit: press, isToday: i == today, in: $0)
                }
            }
        }
    }
}
