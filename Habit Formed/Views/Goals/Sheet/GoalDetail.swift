import SwiftData
import SwiftUI

/// Where a goal stands, the one way to log it, the steps that get it there,
/// when it is for, and what has worked so far.
struct GoalDetail: View {
    @Bindable var goal: YearGoal
    let goals: [YearGoal]
    let habits: [Habit]
    /// The first page of the sheet, which closes rather than goes back.
    let isRoot: Bool
    let onOpenStep: (UUID) -> Void
    let onOpenHabit: (Habit) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(DayTracker.self) private var dayTracker

    @State private var confirmDelete = false
    /// Set by Delete; the goal goes once this page is off screen.
    @State private var deleting: Deletion?
    @State private var editsNumber = false
    @State private var numberText = ""
    @State private var showLook = false

    private enum Deletion { case alone, withSteps }

    var body: some View {
        let today = dayTracker.today
        let plan = YearPlanBuilder.plan(year: goal.year, goals: goals, habits: habits, today: today)

        PageScrollView {
            VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                if let item = plan[goal.id] {
                    GoalHero(item: item, plan: plan, today: today)
                    GoalLogControl(goal: goal, item: item, habits: habits, onOpenHabit: onOpenHabit)
                    if goal.kind != .run {
                        GoalSteps(goal: goal, plan: plan, goals: goals, habits: habits, today: today, onOpenStep: onOpenStep, onOpenHabit: onOpenHabit)
                    }
                    GoalPlanSection(goal: goal, plan: plan, goals: goals)
                    GoalJournal(goal: goal)
                }
            }
            .pageContentInsets()
            .padding(.top, 4)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(goal.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if isRoot { ToolbarItem(placement: .topBarLeading) { Button(role: .close) { dismiss() } } }
            ToolbarItem(placement: .topBarTrailing) { more }
        }
        .sheet(isPresented: $showLook) { GoalLookSheet(goal: goal) }
        .alert("Change the goal", isPresented: $editsNumber) {
            TextField("Name", text: $goal.title)
            if goal.kind != .once {
                TextField("Number", text: $numberText).keyboardType(.decimalPad)
            }
            Button("Done", action: saveNumber)
        }
        .alert("Delete this goal?", isPresented: $confirmDelete) {
            let steps = plan.tree.steps(under: goal.id).count
            Button(steps > 0 ? "Delete, keep its steps" : "Delete", role: .destructive) { delete(.alone) }
            if steps > 0 { Button("Delete with its \(steps) \(steps == 1 ? "step" : "steps")", role: .destructive) { delete(.withSteps) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("What you logged goes too. Habits on Today stay.")
        }
        .onDisappear {
            if let deleting {
                Haptics.error()
                withMotion(AppMotion.settle) {
                    GoalMover.delete(goal, withSteps: deleting == .withSteps, plan: plan, goals: goals, in: modelContext)
                }
            } else {
                try? modelContext.save()
            }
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

    private func delete(_ how: Deletion) {
        deleting = how
        dismiss()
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
