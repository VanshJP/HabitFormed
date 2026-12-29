import SwiftUI

/// One line of the Goals page: the card at the top of a tree or a branch
/// under it, with the landing mark while something is dragged over it.
struct GoalTreeRow: View {
    let row: GoalTree.Row
    let item: GoalItem
    let plan: YearPlan
    let habit: Habit?
    /// The goal at the top of this tree.
    let root: GoalItem
    let nextID: UUID?
    let drag: GoalDrag
    let today: Date
    let onOpen: () -> Void
    let onToggle: () -> Void
    let onFold: () -> Void

    var body: some View {
        content
            .overlay {
                if drag.markedRow == row.id {
                    LandingMark(mark: drag.mark, color: drag.held?.color ?? item.color, depth: row.depth)
                        .allowsHitTesting(false)
                }
            }
            .opacity(isHeld ? 0.3 : 1)
            .motion(AppMotion.snap, value: isHeld)
    }

    @ViewBuilder
    private var content: some View {
        if row.depth == 0 {
            GoalCrown(item: item, steps: plan.datedSteps(under: item.id), nextID: nextID, isOpen: row.isOpen, today: today,
                      onOpen: onOpen, onToggle: onToggle, onFold: onFold)
        } else {
            GoalStepRow(row: row, item: item, habit: habit, treeColor: root.color, isNext: item.id == nextID, today: today,
                        onOpen: onOpen, onToggle: onToggle, onFold: onFold)
        }
    }

    /// In hand, or on the way with the goal that is.
    private var isHeld: Bool {
        guard let held = drag.held else { return false }
        if held.id == item.id { return held.parent == row.parent }
        return !held.isHabit && plan.tree.steps(under: held.id).contains(row.isHabit ? row.parent ?? item.id : item.id)
    }
}
