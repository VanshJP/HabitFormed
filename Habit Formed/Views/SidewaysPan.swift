import SwiftUI
import UIKit

/// A thumb going to the right. It is told from a swipe of the page within a few
/// points, and one that goes up or down is left to the page. Held still it is taken
/// too, before the tile under it is lifted to be moved.
struct SidewaysPan: UIGestureRecognizerRepresentable {
    var isEnabled: Bool
    /// A thumb is on it, whichever way it goes, or has left.
    var touched: (Bool) -> Void
    var began: () -> Void
    /// How far it has come from where it was put down.
    var moved: (CGFloat) -> Void
    /// Where it was let go, and how far a throw would have carried it. Nil when
    /// something else took the touch.
    var ended: ((distance: CGFloat, thrown: CGFloat)?) -> Void

    func makeUIGestureRecognizer(context: Context) -> Recognizer { Recognizer() }

    func updateUIGestureRecognizer(_ recognizer: Recognizer, context: Context) {
        recognizer.touched = touched
        recognizer.isEnabled = isEnabled
    }

    func handleUIGestureRecognizerAction(_ recognizer: Recognizer, context: Context) {
        switch recognizer.state {
        case .began:
            began()
            moved(recognizer.distance)
        case .changed: moved(recognizer.distance)
        case .ended: ended((recognizer.distance, recognizer.thrown))
        case .cancelled, .failed: ended(nil)
        default: break
        }
    }

    final class Recognizer: UIGestureRecognizer {
        /// Less than a page waits for before it scrolls.
        private static let slop: CGFloat = 5
        /// Less than a long press waits for.
        private static let hold: TimeInterval = 0.25

        var touched: ((Bool) -> Void)?
        private(set) var distance: CGFloat = 0
        private var speed: CGFloat = 0
        private var start = CGPoint.zero
        private var last: TimeInterval = 0
        private weak var thumb: UITouch?

        /// What a quarter of a second more at this speed would reach.
        var thrown: CGFloat { distance + speed / 4 }

        init() { super.init(target: nil, action: nil) }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
            for touch in touches where touch !== thumb {
                guard thumb == nil else { ignore(touch, for: event); continue }
                (thumb, start, last) = (touch, touch.location(in: nil), touch.timestamp)
                touched?(true)
                DispatchQueue.main.asyncAfter(deadline: .now() + Self.hold) { [weak self, weak touch] in
                    guard let self, let touch, touch === thumb, state == .possible else { return }
                    state = .began
                }
            }
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let thumb, touches.contains(thumb) else { return }
            let place = thumb.location(in: nil)
            let (x, y) = (place.x - start.x, place.y - start.y)
            let time = thumb.timestamp - last
            if time > 0 { speed = (x - distance) / time }
            (distance, last) = (x, thumb.timestamp)
            if state != .possible {
                state = .changed
            } else if hypot(x, y) >= Self.slop {
                state = x > abs(y) ? .began : .failed
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
            guard let thumb, touches.contains(thumb) else { return }
            // Held still before it was let go, it was not thrown.
            if thumb.timestamp - last > 0.1 { speed = 0 }
            state = state == .possible ? .failed : .ended
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
            state = state == .possible ? .failed : .cancelled
        }

        override func reset() {
            super.reset()
            if thumb != nil { touched?(false) }
            (distance, speed, thumb) = (0, 0, nil)
        }
    }
}
