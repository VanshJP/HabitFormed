import Foundation

/// A year at a glance: its goals and habits, how each stands, and the tree
/// they make. One value for the Goals page, a goal's sheet and the card.
nonisolated struct YearPlan: Hashable, Sendable {
    let year: Int
    /// Goals in the order they are kept, then habits in Today's order.
    let items: [GoalItem]
    let tree: GoalTree
    private let byID: [UUID: GoalItem]

    init(year: Int, items: [GoalItem]) {
        let tree = GoalTree(items: items.map { GoalTree.Item(id: $0.id, isHabit: $0.isHabit, children: $0.children) })
        let isDone = Dictionary(items.map { ($0.id, $0.isDone) }, uniquingKeysWith: { first, _ in first })
        let items = items.map { item in
            var item = item
            let steps = tree.children(of: item.id).filter { !tree.isHabit($0) }
            item.stepCount = steps.count
            item.stepsDone = steps.count { isDone[$0] == true }
            // Something with no number of its own is as far along as its steps.
            if item.kind == .once, !item.isDone, !steps.isEmpty {
                item.fill = Double(item.stepsDone) / Double(steps.count)
            }
            return item
        }
        self.year = year
        self.items = items
        self.tree = tree
        byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    subscript(id: UUID) -> GoalItem? { byID[id] }

    /// Has it any goals, habits aside.
    var hasGoals: Bool { !tree.roots.isEmpty }

    /// The step under `root` to do first: the soonest one still open whose
    /// own steps are done, then whatever comes first down the tree. A step
    /// with no day is wanted by the day of the one it leads to.
    func next(under root: UUID) -> UUID? {
        let ready = tree.steps(under: root).compactMap { byID[$0] }.filter { item in
            !item.isDone && item.stepsDone == item.stepCount
        }
        return ready.enumerated().min { a, b in
            let (first, second) = (wantedBy(a.element.id), wantedBy(b.element.id))
            return first == second ? a.offset < b.offset : first < second
        }?.element.id
    }

    private func wantedBy(_ id: UUID) -> Date {
        var step: UUID? = id
        while let current = step {
            if let date = byID[current]?.date { return date }
            step = tree.parent(of: current)
        }
        return .distantFuture
    }

    /// The dated steps under `root`, soonest first, for its climb.
    func datedSteps(under root: UUID) -> [GoalItem] {
        tree.steps(under: root).compactMap { byID[$0] }.filter { $0.date != nil }.sorted { ($0.date ?? .distantFuture) < ($1.date ?? .distantFuture) }
    }
}
