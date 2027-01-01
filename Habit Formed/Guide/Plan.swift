import Foundation

/// What the guide makes of a few typed words: a goal, not yet begun.
nonisolated struct Plan: Equatable, Sendable {
    var title: String
    var name: String
    var summitOn: Date
    /// The day, and how often, were given and not only supposed.
    var saysDay = false
    var saysPace = false
    var number: Climb.Number?
    /// The number cannot be guessed ("170 lb" from where?), so it is asked.
    var asksStart = false
    var legs: [Climb.Leg]
}
