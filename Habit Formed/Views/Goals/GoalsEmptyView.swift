import SwiftData
import SwiftUI

/// A year with no goals yet: the question, a few answers to tap, and last
/// year's open goals to bring over.
struct GoalsEmptyView: View {
    let year: Int
    let goals: [YearGoal]
    let onStart: (String) -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(DayTracker.self) private var dayTracker

    private static let examples = ["10,000 users", "Run a half marathon in May", "Save $5,000", "Read 20 books", "Learn to swim", "15% body fat"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StarterCard(
                title: "What do you want from \(String(year))?",
                message: "Start with the big one. Then add the steps that get you there",
                examples: Self.examples, onStart: onStart
            )
            // Level with Today's, whose top row has more room under it.
            .padding(.top, 6)
            let left = unfinished
            if !left.isEmpty {
                GlassButton(title: "Bring over \(left.count) from \(String(year - 1))", icon: "arrow.turn.down.right", style: .secondary) { bringOver(left) }
            }
        }
    }

    private var unfinished: [YearGoal] {
        let plan = YearPlanBuilder.plan(year: year - 1, goals: goals, habits: [], today: dayTracker.today)
        let open = Set(plan.items.filter { !$0.isDone && $0.kind != .run }.map(\.id))
        return goals.filter { open.contains($0.id) }
    }

    /// Last year's open goals with their trees, started afresh: a count
    /// begins at nothing, a number to reach from where it got to.
    private func bringOver(_ left: [YearGoal]) {
        Haptics.success()
        var copies: [UUID: UUID] = [:]
        let made = left.map { goal in
            let copy = YearGoal(title: goal.title, year: year, kind: goal.kind, symbol: goal.symbol, colorHex: goal.colorHex,
                                target: goal.targetValue, unit: goal.unitLabel, health: goal.healthSource)
            copy.habitIDs = goal.habitIDs
            copy.sortOrder = goal.sortOrder
            modelContext.insert(copy)
            copies[goal.id] = copy.id
            if goal.kind == .reach, let last = goal.logs.first {
                modelContext.insert(GoalEntry(value: last.value, goal: copy))
            }
            return copy
        }
        for (goal, copy) in zip(left, made) { copy.stackIDs = goal.stackIDs.compactMap { copies[$0] } }
        try? modelContext.save()
    }
}
