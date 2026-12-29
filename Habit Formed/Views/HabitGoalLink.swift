import SwiftData
import SwiftUI

/// The goal a habit is a step to, on the habit's page: why it is worth doing,
/// and a tap from the goal itself. Nothing for a habit that stands alone.
struct HabitGoalLink: View {
    let habit: Habit

    @Query(sort: \YearGoal.year, order: .reverse) private var goals: [YearGoal]
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @State private var openGoal: YearGoal?
    /// Another of the goal's habits, opened from its sheet.
    @State private var openHabit: Habit?

    private var goal: YearGoal? {
        goals.first { $0.habitIDs.contains(habit.id) || $0.stackIDs.contains(habit.id) }
    }

    var body: some View {
        if let goal {
            Button {
                Haptics.light()
                openGoal = goal
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: goal.symbol)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(goal.color.glyphTone)
                    Text("Part of \(goal.title)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 16)
                .frame(minHeight: AppLayout.minHitTarget)
                .controlChrome(in: Capsule())
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityHint("Opens the goal")
            .sheet(item: $openGoal) { goal in
                GoalSheet(goal: goal, goals: goals.filter { $0.year == goal.year }, habits: habits) { other in
                    openGoal = nil
                    if other.id != habit.id { openHabit = other }
                }
            }
            .navigationDestination(item: $openHabit) { HabitDetailView(habit: $0) }
        }
    }
}
