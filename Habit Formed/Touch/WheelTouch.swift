import SwiftUI

/// What a goal's steps are counted on: a drum to turn up for one more and down
/// to take one back, as far as you like, with a key at either side for one at a
/// time. A tap on the drum is one more.
struct WheelTouch: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat

    @State private var roller = Roller()
    @State private var isHeld = false

    /// Between the drums and the key beside them.
    private static let gap: CGFloat = 22

    private var dial: Dial { ask.dial }
    /// How many notches there are to turn it down by.
    private var floor: Int { Int((dial.value / dial.notch + 0.000_1).rounded(.down)) }
    /// And up by, in one turn: it stops at all there is to do.
    private var ceiling: Int { dial.room ?? .max }
    /// What is owed comes down with every step.
    private var way: Int { dial.way == .left ? -1 : 1 }

    /// So many points to a unit that the keys fit beside it.
    private static func size(_ drums: Drums, unit: CGFloat) -> CGFloat { min(unit, (3.5 * unit - 2 * (RoundKey.size + gap)) / drums.span) }

    /// Lower with many drums, which are smaller. None when it is not one of these.
    static func height(of ask: Ask, unit: CGFloat) -> CGFloat? {
        guard case .wheel = ask.dial.instrument, !ask.dial.isMeasured, !ask.isClosed else { return nil }
        return 2.1 * size(Drums(ask.dial, least: ask.drums), unit: unit)
    }

    var body: some View {
        if ask.isClosed {
            WheelFace(drums: Drums(dial), unit: unit)
        } else {
            let drums = shown(), size = Self.size(drums, unit: unit)
            HStack(spacing: Self.gap) {
                RoundKey(name: "One less", symbol: "minus") { turn(-1) }.disabled(floor == 0)
                // Its shadow may be wider than it is.
                Color.clear.frame(width: drums.span * size)
                    .overlay {
                        RollingWheel(roller: roller, start: drums, unit: size, grip: .one)
                            .contentShape(Reach(.wheel(drums), unit: size))
                            .onTapGesture { turn(way) }
                            .gesture(Slide(axis: .vertical, begin: { _ in begin() }, move: { move($0, unit: size) }, end: { end($0, speed: $1, unit: size) }, drop: drop))
                    }
                RoundKey(name: "One more", symbol: "plus") { turn(1) }
            }
            .onAppear { roller.set(drums) }
            .onChange(of: dial) { if !isHeld { roller.roll(to: shown()) } }
        }
    }

    private func begin() {
        Haptics.ready()
        isHeld = true
    }

    private func move(_ height: CGFloat, unit: CGFloat) { roller.hold(turned(by: Spin.faces(height, unit: unit))) }

    private func end(_ height: CGFloat, speed: CGFloat, unit: CGFloat) {
        isHeld = false
        turn(min(max(Spin.landing(height, speed: speed, unit: unit), -floor), ceiling))
    }

    private func drop() {
        isHeld = false
        roller.roll(to: shown())
    }

    /// By so many notches of what it shows, which for what is owed are steps the
    /// other way.
    private func turn(_ notches: Int) {
        guard notches != 0, home.turn(ask, by: notches * way) else { return roller.roll(to: shown()) }
        roller.roll(to: shown(at: Double(notches)))
    }

    /// As it is part way, under a finger.
    private func turned(by notches: Double) -> Drums {
        let end = min(max(notches, -Double(floor)), Double(ceiling)), seat = Spin.seated(end), whole = seat.rounded(.down)
        var turned = shown(at: whole).toward(shown(at: whole + 1), seat - whole)
        // At either end it gives a little, and no more.
        if notches != end { turned.drums[turned.accent] = turned.drums[turned.accent].turned(by: min(max((notches - end) * 0.12, -0.2), 0.2)) }
        return turned
    }

    /// With one for every digit of where it is going, so it never changes size.
    private func shown(at notches: Double = 0) -> Drums {
        var dial = dial
        dial.value = max(dial.value + notches * dial.notch, 0)
        return Drums(dial, least: ask.drums)
    }
}
