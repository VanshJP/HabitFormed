import SwiftUI

nonisolated enum Metrics {
    /// From the edge of the screen to words.
    static let margin: CGFloat = 28
    /// The same at Home, where a row holds words and an instrument.
    static let edge: CGFloat = 20
    /// The least a finger is asked to hit.
    static let touch: CGFloat = 44
    /// As wide as words run on an iPad.
    static let column: CGFloat = 560
    /// The widest the space an instrument sits in grows.
    static let bench: CGFloat = 460
}

nonisolated enum Motion {
    /// Drums turning to another number.
    static let roll = Animation.spring(duration: 0.55, bounce: 0.12)
    /// A key going down, under a finger.
    static let press = Animation.spring(duration: 0.12, bounce: 0)
    /// The same key let up by its spring.
    static let lift = Animation.spring(duration: 0.26, bounce: 0.2)
    /// A goal reached, coming over the page.
    static let finish = Animation.timingCurve(0.5, 0, 0.2, 1, duration: 0.85)
    /// Everything else.
    static let quick = Animation.snappy(duration: 0.28)
}

/// `withAnimation`, held still under Reduce Motion.
func withMotion<Result>(_ animation: Animation, _ change: () throws -> Result) rethrows -> Result {
    try withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, change)
}

extension View {
    /// `animation`, held still under Reduce Motion.
    func motion(_ animation: Animation?, value: some Equatable) -> some View {
        self.animation(UIAccessibility.isReduceMotionEnabled ? nil : animation, value: value)
    }
}
