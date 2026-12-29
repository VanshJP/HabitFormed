import SwiftData
import SwiftUI

/// When a goal is for, and what gets it there: the habits that feed it and,
/// for something that happens on a day, the squares stacked under it.
struct GoalPlanSection: View {
    let goal: YearGoal
    let item: BoardItem
    let items: [BoardItem]
    let habits: [Habit]
    let onOpenHabit: (Habit) -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var showStack = false

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
            if goal.kind != .average, goal.kind != .run { when }
            if goal.kind != .run { helpers }
        }
        .sheet(isPresented: $showStack) { StackPicker(goal: goal, items: items) }
    }

    // MARK: - When

    private var when: some View {
        let bounds = GoalMath.yearInterval(goal.year)
        let last = bounds.end.previousDayStart
        // A number stacked under a key date aims for that day on its own.
        let parent = goal.kind == .reach ? items.first { $0.date != nil && $0.stack.contains(goal.id) } : nil
        return Panel {
            HStack {
                Text(goal.kind == .once ? "Day" : "By")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                if let date = goal.targetDate {
                    DatePicker("Day", selection: Binding(get: { date }, set: { setDate($0.startOfDay) }), in: bounds.start...last, displayedComponents: .date)
                        .labelsHidden()
                    Button { setDate(nil) } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 32, height: AppLayout.minHitTarget)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Any time this year")
                } else {
                    Button(parent.flatMap { parent in parent.date.map { "\($0.formatted(.dateTime.month(.abbreviated).day())), with \(parent.title)" } } ?? "Pick a day") { setDate(max(Date().startOfDay, bounds.start).adding(days: 30).startOfDay) }
                        .font(.subheadline.weight(.medium))
                        .buttonStyle(.textLink)
                        .frame(minHeight: AppLayout.minHitTarget)
                }
            }
            .padding(.horizontal, AppLayout.tilePadding)
            .padding(.vertical, 4)
        }
    }

    private func setDate(_ date: Date?) {
        Haptics.selection()
        let last = GoalMath.yearInterval(goal.year).end.previousDayStart
        withMotion(AppMotion.settle) { goal.targetDate = date.map { min($0, last) } }
        try? modelContext.save()
    }

    // MARK: - What gets you there

    @ViewBuilder
    private var helpers: some View {
        let stacked = items.filter { goal.stackIDs.contains($0.id) }
        let feeding = habits.filter { goal.habitIDs.contains($0.id) }
        let next = GoalMaker.nextStep(for: goal, habits: habits, year: goal.year)
        if goal.kind == .once || !feeding.isEmpty || next != nil {
            GlassSection("What gets you there") {
                Panel {
                    ForEach(stacked) { item in
                        ListRowLabel(icon: item.symbol, tint: item.color, title: item.title, subtitle: item.status(today: Date()), trailing: .none)
                    }
                    ForEach(feeding) { habit in
                        Button { onOpenHabit(habit) } label: {
                            ListRowLabel(icon: habit.symbol, tint: habit.color, title: habit.title, subtitle: "On Today")
                        }
                        .buttonStyle(RowPressStyle())
                    }
                    if let next {
                        Button {
                            Haptics.success()
                            withMotion(AppMotion.settle) {
                                _ = GoalMaker.take(next, for: GoalMaker.Added(goal: goal), year: goal.year, in: modelContext)
                            }
                        } label: {
                            ListRowLabel(icon: "plus", tint: .white, title: next.label, subtitle: next.place, trailing: .none)
                        }
                        .buttonStyle(RowPressStyle())
                    }
                    if goal.kind == .once {
                        Button { Haptics.light(); showStack = true } label: {
                            ListRowLabel(icon: "square.stack.3d.up", tint: .white, title: stacked.isEmpty ? "Stack squares that lead to it" : "Change the stack")
                        }
                        .buttonStyle(RowPressStyle())
                    }
                }
            }
        }
    }
}
