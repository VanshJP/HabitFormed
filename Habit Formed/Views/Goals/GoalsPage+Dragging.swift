import SwiftUI

/// Moving things on the Goals page: what a hold picks up, where letting go
/// puts it, the way off a goal, and scrolling while something is in hand.
extension GoalsPage {
    func hold(_ plan: YearPlan, rows: [GoalTree.Row]) -> HoldAndDrag {
        HoldAndDrag(space: Self.space) { point in
            guard let held = pick(at: point.content, plan: plan, rows: rows) else { return }
            Haptics.heavy()
            let closed = Set(goals.filter { $0.kind == .run }.map(\.id))
            withMotion(AppMotion.snap) { drag.lift(held, tree: plan.tree, rows: rows, closed: closed, at: point) }
        } onMove: { point in
            drag.move(to: point)
        } onDrop: { isMeant in
            guard let held = drag.held else { return }
            let place = isMeant ? drag.place : nil
            withMotion(AppMotion.settle) {
                drag.drop()
                if let place { move(held, to: place, plan: plan) } else { Haptics.light() }
            }
        }
    }

    /// What is under the finger, if it is something that moves.
    private func pick(at point: CGPoint, plan: YearPlan, rows: [GoalTree.Row]) -> GoalDrag.Held? {
        if let id = drag.row(at: point), let row = rows.first(where: { $0.id == id }), let item = plan[row.item] {
            // The habit that keeps a run stays with it.
            if row.isHabit, goals.first(where: { $0.id == row.parent })?.kind == .run { return nil }
            return GoalDrag.Held(id: item.id, isHabit: item.isHabit, parent: row.parent, title: item.title, symbol: item.symbol, color: item.color)
        }
        guard let id = plan.tree.loose.first(where: { viewport.chips[$0]?.contains(point) == true }), let item = plan[id] else { return nil }
        return GoalDrag.Held(id: id, isHabit: true, parent: nil, title: item.title, symbol: item.symbol, color: item.color)
    }

    private func move(_ held: GoalDrag.Held, to place: GoalTree.Place, plan: YearPlan) {
        Haptics.medium()
        let year = goals.filter { $0.year == year }
        let before = GoalMover.snapshot(year)
        let parent = year.first { $0.id == place.parent }
        if held.isHabit {
            guard let habit = habits.first(where: { $0.id == held.id }) else { return }
            GoalMover.move(habit, from: year.first { $0.id == held.parent }, to: parent, in: modelContext)
        } else {
            guard let goal = year.first(where: { $0.id == held.id }) else { return }
            GoalMover.move(goal, to: place, plan: plan, goals: year, in: modelContext)
        }
        undo = held.parent == place.parent ? nil : .move(before, message: parent.map { "Moved to \($0.title)" } ?? (held.isHabit ? "Taken off its goal" : "Now its own goal"))
    }

    /// The way off a goal, where the dock was.
    @ViewBuilder
    var exit: some View {
        if let held = drag.held, held.parent != nil {
            GoalExit(title: held.isHabit ? "Take it off this goal" : "Make it its own goal", isOver: drag.isOverExit)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { drag.exitFrame = $0 }
                // Down where the dock was, which still holds its space.
                .offset(y: 60)
                .transition(.opacity)
        }
    }

    /// Scrolls while something is held near the top or the foot, once it has
    /// been carried there: a thing picked up at the edge stays put.
    func scrollAtEdges() async {
        guard drag.isActive else { return }
        let reach: CGFloat = 90
        while !Task.isCancelled, drag.isActive {
            let above = viewport.frame.minY + reach - drag.screenY
            let below = drag.screenY - (viewport.frame.maxY - reach)
            let push = above > 0 ? -above : below > 0 ? below : 0
            if push != 0, drag.hasTravelled, !drag.isOverExit {
                scroll.scrollTo(y: viewport.offset + push / reach * 11)
            }
            try? await Task.sleep(for: .milliseconds(16))
        }
    }
}

/// What the page knows of its scroll view, kept out of the body: a drag reads
/// it, nothing draws from it.
@MainActor
final class GoalsViewport {
    var offset: CGFloat = 0
    var frame: CGRect = .zero
    var chips: [UUID: CGRect] = [:]
}
