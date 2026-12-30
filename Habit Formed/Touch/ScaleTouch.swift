import SwiftUI

/// The scale. Slide it to today's weight, or tap it to type. It is saved as it
/// comes to rest, and the last of a day is the one that counts.
///
/// It is stiff, like the collar of a good coffee grinder: it takes a push to
/// start, turns less than the finger does, sits in every line on the way, and
/// stops where it is left.
struct ScaleTouch: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat
    var type: () -> Void

    /// Where a finger has it, or where it is coming to rest.
    @State private var tape: Double?
    @State private var isSliding = false

    /// How stiff it is. Nothing here can be judged in a simulator.
    private enum Collar {
        /// How far a finger goes before it gives, in points.
        static let start: CGFloat = 6
        /// How far it turns for as far as the finger goes.
        static let gear = 0.7
        /// How firmly it sits in a line, 0 to 1: slow to leave, then all at once.
        static let seat = 0.9
    }

    var body: some View {
        let value = tape ?? ask.dial.value
        ScaleFace(value: value, unit: unit, morning: ask.dial.morning)
            .motion(isSliding ? Motion.heavy : Motion.seat, value: value)
            .contentShape(Reach(ask.dial.instrument, unit: unit))
            .onTapGesture(perform: type)
            .gesture(Slide(axis: .horizontal, move: move, end: { slid, _ in end(slid) }, drop: { (tape, isSliding, home.weighing) = (nil, false, nil) }))
            .onChange(of: ask.dial.value) { if !isSliding { (tape, home.weighing) = (nil, nil) } }
    }

    /// How many lines a finger has turned it, on its way from one to the next.
    static func lines(slid: CGFloat, unit: CGFloat) -> Double {
        let push = max(abs(slid) - Collar.start, 0) * Collar.gear
        let lines = Double((slid < 0 ? push : -push) / unit) / ScaleFace.whole / Tape.line
        return lines - Collar.seat * sin(2 * .pi * lines) / (2 * .pi)
    }

    private func at(_ slid: CGFloat) -> Double { max(0, ask.dial.value + Self.lines(slid: slid, unit: unit) * Tape.line) }

    private func line(_ value: Double) -> Int { Int((value / Tape.line).rounded()) }

    private func move(_ slid: CGFloat) {
        if !isSliding { Haptics.ready() }
        let was = line(tape ?? ask.dial.value), now = at(slid)
        if was != line(now) {
            Haptics.seat(isWhole: line(now).isMultiple(of: 10))
            home.weighing = .init(goalID: ask.goalID, value: Double(line(now)) * Tape.line)
        }
        (tape, isSliding) = (now, true)
    }

    private func end(_ slid: CGFloat) {
        let step = ask.dial.unit, rest = (at(slid) / step).rounded() * step
        (tape, isSliding) = (rest, false)
        Haptics.land()
        // Slid back to where it was: nothing to write.
        guard abs(rest - ask.dial.value) > step / 2 else { return (tape, home.weighing) = (nil, nil) }
        home.give(ask, rest)
    }
}
