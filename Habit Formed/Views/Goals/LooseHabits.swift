import SwiftUI

/// The year's habits that no goal holds, as chips: tap one to open it, hold
/// it to drag it onto the goal it helps.
struct LooseHabits: View {
    let habits: [GoalItem]
    let heldID: UUID?
    /// Said until the first habit has found its goal.
    let showsHint: Bool
    let onOpen: (GoalItem) -> Void
    let onFrame: (UUID, CGRect) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GlassSectionHeader("Other habits")
            if showsHint {
                Text("Hold one and drag it onto the goal it helps")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            GlassEffectContainer(spacing: 0) {
                FlowLayout.chips {
                    ForEach(habits) { habit in
                        ChoiceChip(title: habit.title, icon: habit.symbol, tint: habit.color, isSelected: false) { onOpen(habit) }
                            .opacity(heldID == habit.id ? 0.35 : 1)
                            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(GoalsPage.space)) } action: { onFrame(habit.id, $0) }
                    }
                }
            }
        }
    }
}
