import SwiftUI

/// The scale. Slide it to today's weight, or tap it to type. It is saved as it
/// comes to rest, and the last of a day is the one that counts.
struct ScaleTouch: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat
    var type: () -> Void

    /// Where a finger has it, or where it is coming to rest.
    @State private var tape: Double?
    @State private var isSliding = false

    var body: some View {
        let value = tape ?? ask.dial.value
        ScaleFace(value: value, unit: unit, morning: ask.dial.morning)
            .motion(isSliding ? nil : Motion.roll, value: value)
            .contentShape(Reach(ask.dial.instrument, unit: unit))
            .onTapGesture(perform: type)
            .gesture(Slide(move: move, end: end, drop: { (tape, isSliding) = (nil, false) }))
            .onChange(of: ask.dial.value) { if !isSliding { tape = nil } }
    }

    private func at(_ slid: CGFloat) -> Double { max(0, ask.dial.value - Double(slid / unit) / ScaleFace.whole) }

    private func move(_ slid: CGFloat) {
        if !isSliding { Haptics.ready() }
        let was = tape ?? ask.dial.value, now = at(slid)
        if was.rounded(.down) != now.rounded(.down) { Haptics.tick() } else if Int(was * 10) != Int(now * 10) { Haptics.graze() }
        (tape, isSliding) = (now, true)
    }

    private func end(_ slid: CGFloat, _ speed: CGFloat) {
        let step = ask.dial.unit
        let rest = (at(slid + speed * 0.04) / step).rounded() * step
        (tape, isSliding) = (rest, false)
        Haptics.land()
        // Slid back to where it was: nothing to write.
        guard abs(rest - ask.dial.value) > step / 2 else { return tape = nil }
        home.give(ask, rest)
    }
}

/// A finger moving sideways, and only sideways: up and down is the page's.
private struct Slide: UIGestureRecognizerRepresentable {
    var move: (CGFloat) -> Void
    /// How far it went, and how fast it was going.
    var end: (CGFloat, CGFloat) -> Void
    var drop: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Sideways { Sideways() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let slid = pan.translation(in: pan.view).x
        switch pan.state {
        case .began, .changed: move(slid)
        case .ended: end(slid, pan.velocity(in: pan.view).x)
        case .cancelled, .failed: drop()
        default: break
        }
    }

    final class Sideways: NSObject, UIGestureRecognizerDelegate {
        /// A thumb that starts by the edge is going back, not weighing.
        private static let edge: CGFloat = 32

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            touch.location(in: nil).x > Self.edge
        }

        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return true }
            let speed = pan.velocity(in: pan.view)
            return abs(speed.x) > abs(speed.y)
        }

        /// The page's scroll, and the swipe back, wait to see which way it goes.
        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer && !(other is UIScreenEdgePanGestureRecognizer)
        }
    }
}
