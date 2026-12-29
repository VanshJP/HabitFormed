import SwiftData
import SwiftUI

/// The year's goals, the app's other page: each big goal a card with the
/// climb to its day, and under it the branches that get it there. Tap a
/// circle to check a step off, tap a goal to open it, hold it to move it.
struct GoalsPage: View {
    static let space = "goals"

    @Environment(DayTracker.self) private var dayTracker
    @Environment(\.modelContext) var modelContext

    let goals: [YearGoal]
    let habits: [Habit]
    @Binding var year: Int
    /// Something is in hand, so the dock makes room for the way off a goal.
    @Binding var isMoving: Bool
    /// Off while Today is showing.
    let isShown: Bool
    let onShare: () -> Void
    /// Opens the add box with words already in it.
    let onStart: (String) -> Void
    let onOpenHabit: (Habit) -> Void

    @State var drag = GoalDrag()
    @State var scroll = ScrollPosition()
    @State var viewport = GoalsViewport()
    @State private var openGoal: YearGoal?
    @State private var celebration = 0
    @State var undo: GoalUndo?

    var body: some View {
        let today = dayTracker.today
        let plan = YearPlanBuilder.plan(year: year, goals: goals, habits: habits, today: today)
        let folded = Set(goals.filter(\.isFolded).map(\.id))
        let rows = plan.tree.rows(folded: folded)
        let doneRoots = Set(plan.tree.roots.filter { plan[$0]?.isDone == true })

        PageScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageTopRow(shareLabel: "Send your year", canShare: !plan.items.isEmpty, onShare: onShare) {
                    GoalsTitle(year: $year, years: years)
                }
                // The toast takes its place; the glass would show it.
                .opacity(undo == nil ? 1 : 0)
                .padding(.bottom, 14)
                if plan.hasGoals {
                    GoalTrees(
                        plan: plan, rows: rows, habits: habits, drag: drag, today: today,
                        onOpen: open, onToggle: toggle, onFold: fold
                    )
                } else {
                    GoalsEmptyView(year: year, goals: goals, onStart: onStart)
                }
                if !plan.tree.loose.isEmpty, plan.hasGoals {
                    LooseHabits(
                        habits: plan.tree.loose.compactMap { plan[$0] }, heldID: drag.held?.id,
                        showsHint: !plan.tree.roots.contains { holdsHabit($0, plan: plan) },
                        onOpen: open, onFrame: { viewport.chips[$0] = $1 }
                    )
                    .padding(.top, 28)
                }
            }
            .coordinateSpace(.named(Self.space))
            .gesture(hold(plan, rows: rows))
            .overlay(alignment: .topLeading) { GoalDragOverlay(drag: drag) }
            .pageContentInsets()
        }
        .scrollPosition($scroll)
        .scrollDisabled(drag.isActive)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { old, new in
            viewport.offset = new
            drag.scrolled(by: new - old)
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { viewport.frame = $0 }
        .task(id: drag.isActive) { await scrollAtEdges() }
        .overlay(alignment: .bottom) { exit }
        .overlay(alignment: .top) { toast }
        .overlay {
            if celebration > 0 {
                ConfettiView(origin: UnitPoint(x: 0.5, y: 0.3)).id(celebration).ignoresSafeArea()
            }
        }
        .sheet(item: $openGoal) { goal in
            GoalSheet(goal: goal, goals: goals, habits: habits, onOpenHabit: { habit in
                openGoal = nil
                onOpenHabit(habit)
            })
        }
        .onChange(of: drag.isActive) { _, isActive in withMotion(AppMotion.settle) { isMoving = isActive } }
        .onChange(of: doneRoots) { old, new in
            // A whole goal reached is the big one; a step has its check.
            guard isShown, new.count == old.count + 1, new.isSuperset(of: old) else { return }
            Haptics.celebrate()
            SoundEffects.perfectDay()
            celebration += 1
        }
    }

    private func holdsHabit(_ root: UUID, plan: YearPlan) -> Bool {
        ([root] + plan.tree.steps(under: root)).contains { id in plan.tree.children(of: id).contains(where: plan.tree.isHabit) }
    }

    // MARK: - Actions

    private func open(_ item: GoalItem) {
        guard !drag.hidesTap else { return }
        Haptics.light()
        if item.isHabit {
            habits.first { $0.id == item.id }.map(onOpenHabit)
        } else {
            openGoal = goals.first { $0.id == item.id }
        }
    }

    private func toggle(_ item: GoalItem) {
        guard !drag.hidesTap, let goal = goals.first(where: { $0.id == item.id }) else { return }
        let isDone = !item.isDone
        if isDone {
            Haptics.success()
            SoundEffects.logChime(progress: 0.6)
        } else {
            Haptics.undo()
        }
        withMotion(AppMotion.settle) {
            goal.setDone(isDone, in: modelContext)
            undo = isDone ? .check(goal) : nil
        }
    }

    private func fold(_ item: GoalItem) {
        guard !drag.hidesTap else { return }
        Haptics.selection()
        withMotion(AppMotion.settle) { goals.first { $0.id == item.id }?.isFolded.toggle() }
        try? modelContext.save()
    }

    @ViewBuilder
    private var toast: some View {
        if let undo {
            UndoToast(message: undo.message, onUndo: {
                withMotion(AppMotion.settle) {
                    undo.take(back: goals, in: modelContext)
                    self.undo = nil
                }
            }, onDismiss: { withMotion(AppMotion.settle) { self.undo = nil } })
            .padding(.horizontal, AppLayout.pageHorizontal)
            .readableColumn()
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    // MARK: - Years

    /// Years with a goal, this one, and next year from October on.
    private var years: [Int] {
        let calendar = Calendar.current
        let now = calendar.component(.year, from: dayTracker.today)
        var years = Set(goals.map(\.year)).union([now, year])
        if calendar.component(.month, from: dayTracker.today) >= 10 { years.insert(now + 1) }
        return years.sorted(by: >)
    }
}
