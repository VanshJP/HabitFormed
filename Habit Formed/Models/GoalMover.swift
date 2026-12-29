import Foundation
import SwiftData

/// Every change to where a goal or a habit sits on the year's trees goes
/// through here, so a goal is never under two others and the order is only
/// written where it changed.
enum GoalMover {
    /// Where everything sat before a move, for Undo.
    struct Snapshot {
        fileprivate let places: [UUID: (steps: String, habits: String, order: Int)]
    }

    static func snapshot(_ goals: [YearGoal]) -> Snapshot {
        Snapshot(places: Dictionary(goals.map { ($0.id, ($0.stackIDsRaw, $0.habitIDsRaw, $0.sortOrder)) }, uniquingKeysWith: { first, _ in first }))
    }

    static func restore(_ snapshot: Snapshot, goals: [YearGoal], in context: ModelContext) {
        for goal in goals {
            guard let was = snapshot.places[goal.id] else { continue }
            if goal.stackIDsRaw != was.steps { goal.stackIDsRaw = was.steps }
            if goal.habitIDsRaw != was.habits { goal.habitIDsRaw = was.habits }
            if goal.sortOrder != was.order { goal.sortOrder = was.order }
        }
        try? context.save()
    }

    // MARK: - Moving

    /// Moves a goal to `place`: under another, or out as one of its own.
    static func move(_ goal: YearGoal, to place: GoalTree.Place, plan: YearPlan, goals: [YearGoal], in context: ModelContext) {
        guard plan.tree.canMove(goal.id, under: place.parent) else { return }
        let year = goals.filter { $0.year == goal.year }
        guard let parent = place.parent.flatMap({ id in year.first { $0.id == id } }) else {
            for other in year { release(goal.id, from: other) }
            let roots = GoalTree.placing(goal.id, in: plan.tree.roots, at: place.index ?? plan.tree.roots.count)
            order(roots, in: year)
            try? context.save()
            return
        }
        let steps = plan.tree.children(of: parent.id).filter { !plan.tree.isHabit($0) }
        let index = place.index ?? dateIndex(for: goal, among: steps.filter { $0 != goal.id }, goals: year)
        for other in year where other.id != parent.id { release(goal.id, from: other) }
        setSteps(GoalTree.placing(goal.id, in: place.index == nil ? steps.filter { $0 != goal.id } : steps, at: index), of: parent, plan: plan)
        parent.isFolded = false
        try? context.save()
    }

    /// Moves a habit from the goal it was picked up under to another, or to
    /// none. It can feed other goals too, which keep it.
    static func move(_ habit: Habit, from old: YearGoal?, to new: YearGoal?, in context: ModelContext) {
        guard old?.id != new?.id else { return }
        old.map { release(habit.id, from: $0) }
        if let new, !new.habitIDs.contains(habit.id), !new.stackIDs.contains(habit.id) {
            new.habitIDs.append(habit.id)
            new.isFolded = false
        }
        try? context.save()
    }

    /// Puts a new goal under `parent`, where its date goes.
    static func place(_ goal: YearGoal, under parent: YearGoal, goals: [YearGoal]) {
        var steps = parent.stackIDs.filter { $0 != goal.id }
        steps.insert(goal.id, at: dateIndex(for: goal, among: steps, goals: goals))
        parent.stackIDs = steps
        parent.isFolded = false
    }

    // MARK: - Deleting

    /// Deletes a goal. Its steps move up to where it was, unless they go
    /// with it.
    static func delete(_ goal: YearGoal, withSteps: Bool, plan: YearPlan, goals: [YearGoal], in context: ModelContext) {
        let year = goals.filter { $0.year == goal.year }
        let steps = plan.tree.children(of: goal.id).filter { !plan.tree.isHabit($0) }
        let going = withSteps ? plan.tree.steps(under: goal.id) : []
        let left = withSteps ? [] : steps
        if let id = plan.tree.parent(of: goal.id), let parent = year.first(where: { $0.id == id }) {
            setSteps(plan.tree.children(of: id).filter { !plan.tree.isHabit($0) }.flatMap { $0 == goal.id ? left : [$0] }, of: parent, plan: plan)
        } else {
            order(plan.tree.roots.flatMap { $0 == goal.id ? left : [$0] }, in: year)
        }
        for other in year where going.contains(other.id) { context.delete(other) }
        context.delete(goal)
        try? context.save()
    }

    // MARK: - Parts

    private static func release(_ id: UUID, from goal: YearGoal) {
        if goal.stackIDs.contains(id) { goal.stackIDs.removeAll { $0 == id } }
        if goal.habitIDs.contains(id) { goal.habitIDs.removeAll { $0 == id } }
    }

    /// A goal's list of steps once held habits too; they stay with the goal.
    private static func setSteps(_ steps: [UUID], of goal: YearGoal, plan: YearPlan) {
        let strays = goal.stackIDs.filter { plan.tree.isHabit($0) && !goal.habitIDs.contains($0) }
        if !strays.isEmpty { goal.habitIDs += strays }
        goal.stackIDs = steps
    }

    private static func order(_ roots: [UUID], in goals: [YearGoal]) {
        for (index, id) in roots.enumerated() {
            guard let goal = goals.first(where: { $0.id == id }), goal.sortOrder != index else { continue }
            goal.sortOrder = index
        }
    }

    /// Before the first step for a later day; one with no day goes last.
    private static func dateIndex(for goal: YearGoal, among steps: [UUID], goals: [YearGoal]) -> Int {
        guard let date = goal.targetDate else { return steps.count }
        return steps.firstIndex { id in
            goals.first { $0.id == id }?.targetDate.map { $0 > date } ?? true
        } ?? steps.count
    }
}
