import Foundation
import SwiftData

/// One thing logged toward a goal: a book finished, a new best on the bench,
/// a body fat reading, or a note on what worked.
@Model
final class GoalEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    /// What it adds to a count, or the reading itself for a number to reach
    /// or hold.
    var value: Double = 1
    /// Written by an Apple Health sync rather than by hand.
    var fromHealth: Bool = false
    var note: String = ""
    /// Words only: `value` counts for nothing.
    var isNote: Bool = false

    var goal: YearGoal?

    init(value: Double, date: Date = Date(), fromHealth: Bool = false, goal: YearGoal? = nil) {
        self.value = value
        self.date = date
        self.fromHealth = fromHealth
        self.goal = goal
    }
}
