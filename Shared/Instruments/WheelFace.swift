import SwiftUI

/// Number drums, standing out of the panel for a thumb to turn.
struct WheelFace: View, Animatable {
    var drums: Drums
    var unit: CGFloat
    /// Which drums a thumb can turn. Those are ridged, and no others.
    var grip = Grip.none
    /// On the orange of a finished day.
    var isWarm = false

    @Environment(\.colorScheme) private var scheme

    /// How far the front of a drum moves from one digit to the next. One digit
    /// has the front of it, and a little of the next at either edge says that
    /// it turns.
    static let face = 1.0

    enum Grip { case none, one, each }

    var animatableData: Turns {
        get { Turns(values: drums.turns) }
        set { if newValue.values.count == drums.count { drums.turns = newValue.values } }
    }

    var body: some View {
        Canvas { context, size in
            let bench = Bench(unit: unit, middle: CGPoint(x: size.width / 2, y: size.height / 2))
            let plain = Enamel.plain(isWarm ? .light : scheme), name = "wheel\(drums.count)"
            bench.well(name, in: context)
            bench.part(name, in: context) { layer in
                for i in drums.drums.indices { draw(i, plain, on: bench, in: layer) }
            }
        }
        .benched(unit, height: 2.2)
        .environment(\.colorScheme, isWarm ? .light : scheme)
        .accessibilityHidden(true)
    }

    private func draw(_ i: Int, _ plain: Enamel, on bench: Bench, in context: GraphicsContext) {
        let whole = bench.rect(drums.centre(i), 0, drums.pitch, 1.8)
        context.fill(Path(whole), with: .color(plain.body))
        print(i, plain.ink, on: bench, in: context)
        if isRidged(i) { context.fill(ridges(i, on: bench), with: .color(.black.opacity(0.3))) }
        drawYours(i, whole, on: bench, in: context)
    }

    /// What is turned to today is a stretch of the same drum, so it rolls in
    /// under the finger.
    private func drawYours(_ i: Int, _ whole: CGRect, on bench: Bench, in context: GraphicsContext) {
        let drum = drums.drums[i]
        guard let plain = drum.plain else { return }
        // Not until it is turned: at rest the edge of the next digit is as
        // plain as this one, and the colour comes with the first of a pull.
        let deep = min(drum.turn - plain.lowerBound, plain.upperBound - drum.turn), share = min(max((0.5 - deep) / 0.2, 0), 1)
        guard share > 0 else { return }
        func edge(_ turn: Double) -> CGFloat {
            bench(Barrel.drum.place(along: min(max((drum.turn - turn) * Self.face, -1.5), 1.5), across: 0)).y
        }
        let (top, bottom) = (edge(plain.lowerBound), edge(plain.upperBound))
        var yours = Path(CGRect(x: whole.minX, y: whole.minY, width: whole.width, height: max(top - whole.minY, 0)))
        yours.addRect(CGRect(x: whole.minX, y: bottom, width: whole.width, height: max(whole.maxY - bottom, 0)))
        var mine = context
        mine.clip(to: yours)
        mine.opacity = share
        mine.drawLayer { mine in
            mine.fill(Path(whole), with: .color(Enamel.yours.body))
            print(i, Enamel.yours.ink, on: bench, in: mine)
            if isRidged(i) { mine.fill(ridges(i, on: bench), with: .color(.black.opacity(0.3))) }
        }
    }

    private func isRidged(_ i: Int) -> Bool { grip == .each || grip == .one && i == drums.accent }

    /// Notches cut along the edge of a drum, for a thumb.
    private func ridges(_ i: Int, on bench: Bench) -> Path {
        let turn = drums.drums[i].turn * Self.face, step = Self.face / 16
        let edge = drums.centre(i) + drums.pitch / 2 - 0.045, long = drums.pitch * 0.075
        var path = Path()
        for k in Int(((turn - 1) / step).rounded(.up))...Int(((turn + 1) / step).rounded(.down)) {
            bench.rule(on: .drum, along: turn - Double(k) * step, from: edge, long: -long, thick: step * 0.5, into: &path)
        }
        return path
    }

    /// What is printed on one drum, where it can be seen. A digit fades as it
    /// turns away, so the one in front is the one that is read.
    private func print(_ i: Int, _ ink: Color, on bench: Bench, in context: GraphicsContext) {
        let drum = drums.drums[i]
        let em = drums.pitch * (drums.count > 3 ? 0.98 : 0.96)
        let near = Int(drum.turn.rounded())
        for k in near - 1...near + 1 where !drums.isBlank(k, on: i) {
            let along = (drum.turn - Double(k)) * Self.face
            guard abs(along) < 1.5 else { continue }
            let digit = ((k % drum.faces) + drum.faces) % drum.faces
            var path = Path()
            bench.print(.of("\(digit)"), em: em, on: .drum, along: along, across: drums.centre(i), into: &path)
            // No comma with nothing before it.
            if !drum.mark.isEmpty, i > 0, !drums.isBlank(Int(drums.drums[i - 1].turn.rounded()), on: i - 1) {
                bench.print(.of(drum.mark), em: em, on: .drum, along: along, across: drums.centre(i) - drums.pitch / 2 + 0.085 * em, into: &path)
            }
            context.fill(path, with: .color(ink.opacity(1 - 0.5 * min(max((abs(along) - 0.3) / 0.6, 0), 1))))
        }
    }
}

/// Where every drum stands, so SwiftUI can turn them all.
nonisolated struct Turns: VectorArithmetic {
    var values: [Double] = []

    static let zero = Turns()
    static func + (a: Turns, b: Turns) -> Turns { a.with(b, +) }
    static func - (a: Turns, b: Turns) -> Turns { a.with(b, -) }
    mutating func scale(by amount: Double) { values = values.map { $0 * amount } }
    var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

    private func with(_ other: Turns, _ sum: (Double, Double) -> Double) -> Turns {
        let count = max(values.count, other.values.count)
        return Turns(values: (0..<count).map { sum(values[safe: $0] ?? 0, other.values[safe: $0] ?? 0) })
    }
}
