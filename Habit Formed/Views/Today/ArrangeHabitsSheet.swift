import SwiftData
import SwiftUI

/// Drag habits into the order Today shows them.
struct ArrangeHabitsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)]) private var habits: [Habit]

    var body: some View {
        NavigationStack {
            List {
                ForEach(habits) { habit in
                    Label(habit.title, systemImage: habit.symbol).labelStyle(HabitLabelStyle(color: habit.color))
                }
                .onMove { source, destination in
                    Habit.move(habits, from: source, to: destination, in: modelContext)
                    Haptics.selection()
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Arrange habits")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } } }
        }
    }
}

/// A habit in a list: its glyph in its own colour, and its name.
struct HabitLabelStyle: LabelStyle {
    var color: Color

    func makeBody(configuration: Configuration) -> some View {
        Label { configuration.title.foregroundStyle(.primary) } icon: { configuration.icon.foregroundStyle(color.glyphTone) }
    }
}
