import SwiftData
import SwiftUI

/// A goal opened over the page, half height so its tree stays in view. Its
/// steps open inside it.
struct GoalSheet: View {
    let goal: YearGoal
    let goals: [YearGoal]
    let habits: [Habit]
    let onOpenHabit: (Habit) -> Void

    @State private var path: [UUID] = []

    var body: some View {
        NavigationStack(path: $path) {
            detail(goal)
                .navigationDestination(for: UUID.self) { id in
                    if let step = goals.first(where: { $0.id == id }) { detail(step) }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground { AppBackground(style: .subtle) }
    }

    private func detail(_ goal: YearGoal) -> some View {
        GoalDetail(goal: goal, goals: goals, habits: habits, isRoot: goal.id == self.goal.id, onOpenStep: { path.append($0) }, onOpenHabit: onOpenHabit)
    }
}
