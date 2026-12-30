import Foundation

nonisolated extension Guide {
    /// A trail written for one order.
    struct Outline: Equatable, Sendable {
        /// Two or three words for under the mountain.
        var name: String
        var style: Style
        var legs: [Draft]
        var number: Climb.Number?
        var asksStart = false
    }
}
