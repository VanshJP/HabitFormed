import Foundation
import SwiftData

/// A goal as a version of this app kept it in December. Nothing shows or writes
/// these any more: they are here so that a store that holds some opens with
/// everything still in it. Never rename or remove a property.
@Model
final class YearGoal {
    var id: UUID = UUID()
    var year: Int = 0
    var title: String = ""
    var symbol: String = "flag.fill"
    var colorHex: String = "#0D8488"
    var createdAt: Date = Date()
    var kindRaw: String = "milestone"
    var healthSourceRaw: String = "none"
    var targetValue: Double = 1
    var unitLabel: String = ""
    var healthValue: Double = 0
    var targetDate: Date?
    var completedAt: Date?
    @Attribute(originalName: "linkedHabitIDsRaw") var habitIDsRaw: String = ""
    @Attribute(originalName: "supportingGoalIDsRaw") var stackIDsRaw: String = ""
    var sortOrder: Int = 0
    var isFolded: Bool = false
    @Relationship(deleteRule: .cascade, inverse: \GoalEntry.goal) var entries: [GoalEntry]? = []

    init() {}
}

/// Something logged toward one of them.
@Model
final class GoalEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var value: Double = 1
    var fromHealth: Bool = false
    var note: String = ""
    var isNote: Bool = false
    var goal: YearGoal?

    init() {}
}
