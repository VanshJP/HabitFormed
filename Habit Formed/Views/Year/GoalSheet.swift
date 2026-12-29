import SwiftData
import SwiftUI

/// One square opened: where it stands, the one way to log it, and under that
/// its day and what gets it there.
struct GoalSheet: View {
    @Bindable var goal: YearGoal
    let goals: [YearGoal]
    let habits: [Habit]
    let onOpenHabit: (Habit) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(DayTracker.self) private var dayTracker

    @State private var confirmDelete = false
    /// Set by Delete; the goal goes once the sheet is off screen.
    @State private var deleteOnClose = false
    @State private var editsNumber = false
    @State private var numberText = ""
    @State private var showLook = false

    var body: some View {
        let items = BoardBuilder.items(year: goal.year, goals: goals, habits: habits, today: dayTracker.today)
        let item = items.first { $0.id == goal.id }

        NavigationStack {
            PageScrollView {
                VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                    if let item {
                        GoalHero(item: item, today: dayTracker.today)
                        GoalLogControl(goal: goal, item: item, habits: habits, onOpenHabit: onOpenHabit)
                        GoalPlanSection(goal: goal, item: item, items: items, habits: habits, onOpenHabit: onOpenHabit)
                        GoalLogList(goal: goal)
                    }
                }
                .pageContentInsets()
                .padding(.top, 4)
            }
            .navigationTitle(goal.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(role: .close) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { more }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground { AppBackground(style: .subtle) }
        .sheet(isPresented: $showLook) { GoalLookSheet(goal: goal) }
        .alert("Change the goal", isPresented: $editsNumber) {
            TextField("Name", text: $goal.title)
            if goal.kind != .once {
                TextField("Number", text: $numberText).keyboardType(.decimalPad)
            }
            Button("Done", action: saveNumber)
        }
        .alert("Delete this goal?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) {
                deleteOnClose = true
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Its logs go too. Habits on Today stay.")
        }
        .onDisappear {
            if deleteOnClose {
                Haptics.error()
                modelContext.delete(goal)
            }
            try? modelContext.save()
        }
    }

    private var more: some View {
        Menu {
            Button(goal.kind == .once ? "Rename" : "Change name or number", systemImage: "pencil") {
                numberText = goal.targetValue.formatted(.number.grouping(.never))
                editsNumber = true
            }
            Button("Icon and color", systemImage: "paintpalette") { showLook = true }
            Button("Delete", systemImage: "trash", role: .destructive) { Haptics.warning(); confirmDelete = true }
        } label: {
            Image(systemName: "ellipsis")
        }
        .accessibilityLabel("More")
    }

    private func saveNumber() {
        if goal.kind != .once, let value = try? Double(numberText, format: .number), value > 0 {
            goal.targetValue = value
            if goal.kind == .run, let habit = habits.first(where: { goal.habitIDs.first == $0.id }) {
                habit.setRun(value.safeRounded, in: modelContext)
            }
        }
        try? modelContext.save()
    }
}
