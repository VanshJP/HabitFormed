import SwiftUI

/// A finger moving one way and no other: across, or up and down. The page's own
/// scroll and the swipe back wait to see which it is, so neither can take what
/// was meant for the thing under the finger.
struct Slide: UIGestureRecognizerRepresentable {
    var axis: Axis
    /// Faster than this, in points a second, it is the page's.
    var most = CGFloat.infinity
    /// Where the finger came down.
    var begin: (CGPoint) -> Void = { _ in }
    /// How far it has gone.
    var move: (CGFloat) -> Void
    /// How far it went, and how fast it still was, in points a second.
    var end: (CGFloat, CGFloat) -> Void
    /// Taken away by the system.
    var drop: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> OneWay { OneWay(axis: axis, most: most) }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let slid = pan.translation(in: pan.view), speed = pan.velocity(in: pan.view)
        switch pan.state {
        case .began:
            let now = context.converter.localLocation
            begin(CGPoint(x: now.x - slid.x, y: now.y - slid.y))
            move(along(slid))
        case .changed: move(along(slid))
        case .ended: end(along(slid), along(speed))
        case .cancelled, .failed: drop()
        default: break
        }
    }

    private func along(_ point: CGPoint) -> CGFloat { axis == .horizontal ? point.x : point.y }

    final class OneWay: NSObject, UIGestureRecognizerDelegate {
        private let axis: Axis, most: CGFloat
        /// A thumb that starts by the edge and goes across is going back.
        private static let edge: CGFloat = 32

        init(axis: Axis, most: CGFloat) { (self.axis, self.most) = (axis, most) }

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            if axis == .horizontal { return touch.location(in: nil).x > Self.edge }
            // A finger that stops a page still on its way turns nothing.
            let page = sequence(first: touch.view, next: { $0?.superview }).lazy.compactMap { $0 as? UIScrollView }.first
            return page.map { !$0.isDecelerating && !$0.isDragging } ?? true
        }

        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return true }
            let speed = pan.velocity(in: pan.view)
            return axis == .horizontal ? abs(speed.x) > abs(speed.y) : abs(speed.y) > abs(speed.x) && abs(speed.y) < most
        }

        func gestureRecognizer(_ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer && !(other is UIScreenEdgePanGestureRecognizer)
        }
    }
}
