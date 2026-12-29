import Foundation
import SwiftData
import SwiftUI

/// A goal for one year, or a step toward one: which it is depends only on
/// whether another goal holds it. How it is measured is read from its name
/// when it is made (`GoalGuess`), never asked for.
@Model
final class YearGoal {
    var id: UUID = UUID()
    /// The year it is planned for.
    var year: Int = 0
    var title: String = ""
    var symbol: String = "flag.fill"
    var colorHex: String = "#0D8488"
    var createdAt: Date = Date()

    var kindRaw: String = GoalKind.once.rawValue
    var healthSourceRaw: String = GoalHealthSource.none.rawValue
    var targetValue: Double = 1
    /// "books", "lb", "%".
    var unitLabel: String = ""
    /// The year's total or average as Apple Health last gave it.
    var healthValue: Double = 0
    /// The day it is for. Nil is any time in its year.
    var targetDate: Date?
    /// When a one-time goal was done.
    var completedAt: Date?

    /// The habits that feed it, comma-joined ids. A run is kept by the first.
    @Attribute(originalName: "linkedHabitIDsRaw")
    var habitIDsRaw: String = ""
    /// The goals under it, the steps that lead to it, in order.
    @Attribute(originalName: "supportingGoalIDsRaw")
    var stackIDsRaw: String = ""
    /// Its place among the year's goals, for one that is not a step.
    var sortOrder: Int = 0
    /// Its steps are folded away on the Goals page.
    var isFolded: Bool = false

    @Relationship(deleteRule: .cascade, inverse: \GoalEntry.goal)
    var entries: [GoalEntry]? = []

    init(title: String, year: Int, kind: GoalKind = .once, symbol: String = "flag.fill", colorHex: String = "#0D8488",
         target: Double = 1, unit: String = "", health: GoalHealthSource = .none, date: Date? = nil) {
        self.title = title
        self.year = year
        self.kindRaw = kind.rawValue
        self.symbol = symbol
        self.colorHex = colorHex
        self.targetValue = target
        self.unitLabel = unit
        self.healthSourceRaw = health.rawValue
        self.targetDate = date
    }

    // MARK: - Computed

    var kind: GoalKind { GoalKind(rawValue: kindRaw) ?? .once }
    var healthSource: GoalHealthSource { GoalHealthSource(rawValue: healthSourceRaw) ?? .none }
    var color: Color { Color(hex: colorHex) }

    var habitIDs: [UUID] {
        get { Self.ids(habitIDsRaw) }
        set { habitIDsRaw = newValue.map(\.uuidString).joined(separator: ",") }
    }

    var stackIDs: [UUID] {
        get { Self.ids(stackIDsRaw) }
        set { stackIDsRaw = newValue.map(\.uuidString).joined(separator: ",") }
    }

    private static func ids(_ raw: String) -> [UUID] {
        raw.split(separator: ",").compactMap { UUID(uuidString: String($0)) }
    }

    /// The numbers logged, newest first.
    var logs: [GoalEntry] { journal.filter { !$0.isNote } }

    /// Everything written down about it, numbers and notes, newest first.
    var journal: [GoalEntry] { (entries ?? []).sorted { $0.date > $1.date } }

    // MARK: - Facts

    /// What it is worked out from. `parentDate` is the nearest day above it on
    /// its tree, `run` the longest run of its habit.
    func facts(today: Date, parentDate: Date?, run: Int) -> GoalFacts {
        let bounds = GoalMath.yearInterval(year)
        let logs = logs
        var facts = GoalFacts(
            kind: kind, current: 0, target: targetValue, unit: unitLabel,
            from: healthSource.isYearTotal ? bounds.start : max(bounds.start, createdAt.startOfDay),
            until: targetDate ?? bounds.end
        )
        switch kind {
        case .once:
            facts.isDone = completedAt != nil
        case .count:
            facts.current = healthSource.isYearTotal ? healthValue : logs.reduce(0) { $0 + $1.value }
            facts.isDone = facts.current >= targetValue
        case .reach:
            facts.start = logs.last?.value
            facts.current = logs.first?.value ?? 0
            // A number kept as a step is for the day it leads to; a year's
            // count keeps its year.
            facts.until = targetDate ?? parentDate ?? bounds.end
            facts.from = max(bounds.start, (logs.last?.date ?? createdAt).startOfDay)
            // The first reading is where it starts. Once reached it stays
            // reached, so it never empties again.
            if let start = facts.start {
                let isDown = start > targetValue
                facts.isDone = logs.contains { isDown ? $0.value <= targetValue : $0.value >= targetValue }
            }
        case .average:
            facts.current = healthSource.isYearTotal ? healthValue
                : logs.isEmpty ? 0 : logs.reduce(0) { $0 + $1.value } / Double(logs.count)
            facts.isDone = today >= bounds.end && facts.current >= targetValue
        case .run:
            facts.current = Double(run)
            facts.isDone = facts.current >= targetValue
        }
        return facts
    }

    // MARK: - Logging

    @discardableResult
    func log(_ value: Double, in context: ModelContext) -> GoalEntry {
        let entry = GoalEntry(value: value, goal: self)
        context.insert(entry)
        try? context.save()
        return entry
    }

    /// Writes down what worked, or anything else worth keeping.
    func note(_ text: String, in context: ModelContext) {
        let entry = GoalEntry(value: 0, goal: self)
        entry.note = text
        entry.isNote = true
        context.insert(entry)
        try? context.save()
    }

    func setDone(_ done: Bool, in context: ModelContext) {
        completedAt = done ? Date() : nil
        try? context.save()
    }
}
