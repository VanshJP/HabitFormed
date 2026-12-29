import SwiftUI

/// Every goal of the year with its branches, one line under another. Each
/// line tells the drag where it is, so a finger can be matched to it.
struct GoalTrees: View {
    let plan: YearPlan
    let rows: [GoalTree.Row]
    let habits: [Habit]
    let drag: GoalDrag
    let today: Date
    let onOpen: (GoalItem) -> Void
    let onToggle: (GoalItem) -> Void
    let onFold: (GoalItem) -> Void

    var body: some View {
        let tops = roots
        let next = Dictionary(plan.tree.roots.map { ($0, plan.next(under: $0)) }, uniquingKeysWith: { first, _ in first })
        VStack(spacing: 0) {
            ForEach(rows) { row in
                if let item = plan[row.item], let top = tops[row.id], let root = plan[top] {
                    GoalTreeRow(
                        row: row, item: item, plan: plan, habit: row.isHabit ? habits.first { $0.id == row.item } : nil,
                        root: root, nextID: next[top] ?? nil, drag: drag, today: today,
                        onOpen: { onOpen(item) }, onToggle: { onToggle(item) }, onFold: { onFold(item) }
                    )
                    .padding(.top, row.depth > 0 || row.id == rows.first?.id ? 0 : 12)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GoalsPage.space)) } action: { drag.frames[row.id] = $0 }
                    .onDisappear { drag.frames[row.id] = nil }
                    .transition(.opacity)
                }
            }
        }
    }

    /// The goal at the top of each row's tree.
    private var roots: [GoalTree.Row.ID: UUID] {
        var top: UUID?
        var tops: [GoalTree.Row.ID: UUID] = [:]
        for row in rows {
            if row.depth == 0 { top = row.item }
            tops[row.id] = top
        }
        return tops
    }
}
