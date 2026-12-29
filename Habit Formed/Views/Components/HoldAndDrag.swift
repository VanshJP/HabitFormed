import SwiftUI
import UIKit

/// Hold, then move: one gesture for a whole page of rows. UIKit's long press,
/// because it leaves scrolling and taps alone until the hold is made and then
/// takes the finger for itself.
struct HoldAndDrag: UIGestureRecognizerRepresentable {
    /// Where the finger is, on the content (which scrolls) and on the screen.
    struct Point: Equatable {
        var content: CGPoint
        var screen: CGPoint
    }

    /// The content's own coordinate space.
    let space: String
    let onLift: (Point) -> Void
    let onMove: (Point) -> Void
    /// False when the system took the touch back.
    let onDrop: (Bool) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0.32
        recognizer.allowableMovement = 10
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        let point = Point(content: context.converter.location(in: .named(space)), screen: context.converter.location(in: .global))
        switch recognizer.state {
        case .began: onLift(point)
        case .changed: onMove(point)
        case .ended: onDrop(true)
        case .cancelled, .failed: onDrop(false)
        default: break
        }
    }
    /// Counts the hold while the buttons under it are still pressed, or the
    /// first of them would keep the touch; never alongside a scroll.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            !(other is UIPanGestureRecognizer)
        }
    }
}
