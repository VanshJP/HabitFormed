import SwiftUI

/// A weight in figures, and as it is slid, so that it can be let go on the very
/// line. Only this is drawn again.
struct WeightNow: View {
    var ask: Ask
    var home: HomeModel?
    /// What there is left to go, after it.
    var toGo: ((Double) -> String)?

    var body: some View {
        let held = home?.weighing.flatMap { $0.goalID == ask.goalID ? $0.value : nil }, dial = held.map(ask.dial.at) ?? ask.dial
        Text(dial.short + (toGo.map { ", " + $0(dial.value) } ?? "")).monospacedDigit()
    }
}
