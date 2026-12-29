import SwiftData
import SwiftUI

/// When a goal is for, and the goal it leads to: the same two things a drag
/// on the page says, for when dragging is not handy.
struct GoalPlanSection: View {
    let goal: YearGoal
    let plan: YearPlan
    let goals: [YearGoal]

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        let homes = plan.tree.rows().filter { !$0.isHabit && $0.item != goal.id && plan[$0.item]?.kind != .run && plan.tree.canMove(goal.id, under: $0.item) }
        if hasDay || !homes.isEmpty {
            Panel(dividerInset: AppLayout.tilePadding) {
                if hasDay { when }
                if !homes.isEmpty { under(homes) }
            }
        }
    }

    private var hasDay: Bool { goal.kind != .average && goal.kind != .run }

    // MARK: - When

    private var when: some View {
        let bounds = GoalMath.yearInterval(goal.year)
        return row(goal.kind == .once ? "Day" : "By") {
            if let date = goal.targetDate {
                DatePicker("Day", selection: Binding(get: { date }, set: { setDate($0.startOfDay) }), in: bounds.start...bounds.end.previousDayStart, displayedComponents: .date)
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
                Button("Pick a day") { setDate(max(Date().startOfDay, bounds.start).adding(days: 30).startOfDay) }
                    .font(.subheadline.weight(.medium))
                    .buttonStyle(.textLink)
                    .frame(minHeight: AppLayout.minHitTarget)
            }
        }
    }

    private func setDate(_ date: Date?) {
        Haptics.selection()
        let last = GoalMath.yearInterval(goal.year).end.previousDayStart
        withMotion(AppMotion.settle) { goal.targetDate = date.map { min($0, last) } }
        try? modelContext.save()
    }

    // MARK: - Under

    private func under(_ homes: [GoalTree.Row]) -> some View {
        let parent = plan.tree.parent(of: goal.id)
        return row("Leads to") {
            Menu {
                Picker("Leads to", selection: Binding(get: { parent }, set: { move(to: $0) })) {
                    Text("Its own goal").tag(UUID?.none)
                    ForEach(homes) { home in
                        if let item = plan[home.item] {
                            Label(item.title, systemImage: item.symbol).tag(UUID?.some(item.id))
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(parent.flatMap { plan[$0]?.title } ?? "Its own goal")
                        .lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").font(.caption.weight(.semibold))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.75))
                .frame(minHeight: AppLayout.minHitTarget)
                .contentShape(.rect)
            }
            .menuOrder(.fixed)
        }
    }

    private func move(to parent: UUID?) {
        guard parent != plan.tree.parent(of: goal.id) else { return }
        Haptics.selection()
        withMotion(AppMotion.settle) {
            GoalMover.move(goal, to: GoalTree.Place(parent: parent), plan: plan, goals: goals, in: modelContext)
        }
    }

    private func row<Control: View>(_ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            Spacer(minLength: 12)
            control()
        }
        .padding(.horizontal, AppLayout.tilePadding)
        .padding(.vertical, 4)
    }
}
