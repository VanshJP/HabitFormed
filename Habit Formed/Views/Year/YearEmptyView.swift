import SwiftData
import SwiftUI

/// A year with nothing in it yet: the empty board, the question, and last
/// year's open goals to bring over.
struct YearEmptyView: View {
    let year: Int
    let goals: [YearGoal]
    let onAdd: () -> Void

    @Environment(\.modelContext) private var modelContext
    @Environment(DayTracker.self) private var dayTracker

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            BoardGrid(items: [], today: dayTracker.today, onAdd: onAdd, onTap: { _ in })
            VStack(alignment: .leading, spacing: 4) {
                Text("What do you want from \(String(year))?")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                Text("Write it the way you'd say it. Every goal gets a square, and the board grows with you")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            let left = unfinished
            if !left.isEmpty {
                GlassButton(title: "Bring over \(left.count) from \(String(year - 1))", icon: "arrow.turn.down.right", style: .secondary) { bringOver(left) }
            }
        }
    }

    private var unfinished: [YearGoal] {
        let items = BoardBuilder.items(year: year - 1, goals: goals, habits: [], today: dayTracker.today)
        let open = Set(items.filter { !$0.isDone && $0.kind != .run }.map(\.id))
        return goals.filter { open.contains($0.id) }
    }

    /// Last year's open goals, started afresh: a count begins at nothing, a
    /// number to reach from where it got to.
    private func bringOver(_ left: [YearGoal]) {
        Haptics.success()
        for goal in left {
            let copy = YearGoal(title: goal.title, year: year, kind: goal.kind, symbol: goal.symbol, colorHex: goal.colorHex,
                                target: goal.targetValue, unit: goal.unitLabel, health: goal.healthSource)
            copy.habitIDs = goal.habitIDs
            modelContext.insert(copy)
            if goal.kind == .reach, let last = goal.logs.first {
                modelContext.insert(GoalEntry(value: last.value, goal: copy))
            }
        }
        try? modelContext.save()
    }
}
