import SwiftUI
import UIKit

/// Named motion tokens, so motion reads as one system instead of several
/// independent guesses that happen to be close.
enum AppMotion {

    /// Press and selection feedback. The shortest motion that still reads as motion.
    static let snap = Animation.spring(response: 0.3, dampingFraction: 0.7)

    /// Content arriving or rearranging: cards, sheet contents, list inserts.
    static let settle = Animation.spring(response: 0.4, dampingFraction: 0.85)

    /// Matched-geometry travel, e.g. a selected pill sliding to its place.
    static let slide = Animation.spring(response: 0.38, dampingFraction: 0.82)
}

// MARK: - Reduce-Motion-aware modifiers

private struct MotionModifier<V: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let animation: Animation
    let value: V

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

extension View {
    /// `.animation(_:value:)` that goes still under Reduce Motion.
    func motion<V: Equatable>(_ animation: Animation, value: V) -> some View {
        modifier(MotionModifier(animation: animation, value: value))
    }

    /// Morphs an SF Symbol when `value` changes (play to pause, copy to
    /// checkmark) instead of cutting between glyphs. The replace effect runs in
    /// the symbol renderer, so it costs no layout or body work, and it goes
    /// still under Reduce Motion.
    func symbolSwap<V: Equatable>(_ value: V) -> some View {
        contentTransition(.symbolEffect(.replace))
            .motion(AppMotion.snap, value: value)
    }
}

/// `withAnimation` that goes still under Reduce Motion, for a change made in
/// an action rather than keyed to a value (`motion(_:value:)`).
@discardableResult
func withMotion<Result>(_ animation: Animation?, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, body)
}
