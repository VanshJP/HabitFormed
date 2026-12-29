import Foundation

/// The year's goals as trees: a big goal, the steps that lead to it, theirs,
/// and the habits that feed any of them. Built from the ids each goal already
/// keeps, so a drag is only a change to those lists. Pure, so
/// `Scripts/check-goal-tree.sh` can run it.
nonisolated struct GoalTree: Hashable, Sendable {
    /// What a goal or a habit brings to the tree.
    struct Item: Equatable, Sendable {
        let id: UUID
        var isHabit = false
        /// The goals and habits kept under it, in order.
        var children: [UUID] = []
    }

    /// One line of the page, reading down the tree.
    struct Row: Identifiable, Equatable, Hashable, Sendable {
        /// A goal is in one place; a habit can feed several, so its row is
        /// named for the goal it is under too.
        let id: String
        let item: UUID
        let isHabit: Bool
        /// 0 for a goal of its own, 1 for its steps, 2 for theirs.
        let depth: Int
        let parent: UUID?
        /// Its place among everything under its parent.
        let index: Int
        /// The last of its parent's branches, where the trunk ends.
        let isLast: Bool
        /// Per level above its parent's: whether that trunk runs on past it.
        let trunks: [Bool]
        /// Steps under it, folded away or not.
        let count: Int
        let isOpen: Bool
    }

    /// Where a dragged goal or habit would land.
    struct Place: Equatable, Hashable, Sendable {
        /// The goal it goes under; nil is a goal of its own.
        var parent: UUID?
        /// Among what is there already; nil puts it where its date goes.
        var index: Int?
    }

    /// Steps of steps of steps: past this the branches no longer fit a phone.
    static let maxDepth = 4

    /// Every goal of its own, in order.
    let roots: [UUID]
    /// Habits no goal holds.
    let loose: [UUID]
    private let children: [UUID: [UUID]]
    private let parents: [UUID: UUID]
    private let habits: Set<UUID>

    /// Lists can hold ids that are gone, a goal kept under two others, or a
    /// loop: the first parent in order keeps a step, and what would close a
    /// loop is let go.
    init(items: [Item]) {
        let known = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let habits = Set(items.filter(\.isHabit).map(\.id))
        var parents: [UUID: UUID] = [:]
        var children: [UUID: [UUID]] = [:]
        var held: Set<UUID> = []
        for item in items where !item.isHabit {
            for id in item.children where known[id] != nil && id != item.id {
                guard !(children[item.id] ?? []).contains(id) else { continue }
                if habits.contains(id) {
                    children[item.id, default: []].append(id)
                    held.insert(id)
                    continue
                }
                guard parents[id] == nil else { continue }
                var above: UUID? = item.id
                while let current = above, current != id { above = parents[current] }
                guard above == nil else { continue }
                parents[id] = item.id
                children[item.id, default: []].append(id)
            }
        }
        self.habits = habits
        self.parents = parents
        self.children = children
        roots = items.filter { !$0.isHabit && parents[$0.id] == nil }.map(\.id)
        loose = items.filter { $0.isHabit && !held.contains($0.id) }.map(\.id)
    }

    func children(of id: UUID) -> [UUID] { children[id] ?? [] }
    func parent(of id: UUID) -> UUID? { parents[id] }
    func isHabit(_ id: UUID) -> Bool { habits.contains(id) }

    /// The goals under `id`, however deep, without it.
    func steps(under id: UUID) -> [UUID] {
        children(of: id).filter { !habits.contains($0) }.flatMap { [$0] + steps(under: $0) }
    }

    /// How many levels of goals hang under `id`.
    private func height(of id: UUID) -> Int {
        children(of: id).map { 1 + height(of: $0) }.max() ?? 0
    }

    private func depth(of id: UUID) -> Int {
        var depth = 0, above = parents[id]
        while let current = above { depth += 1; above = parents[current] }
        return depth
    }

    // MARK: - Rows

    /// Every goal's row, down each tree in turn, less what is folded.
    func rows(folded: Set<UUID> = []) -> [Row] {
        roots.enumerated().flatMap { index, id in
            rows(id, parent: nil, index: index, depth: 0, isLast: true, trunks: [], folded: folded)
        }
    }

    private func rows(_ id: UUID, parent: UUID?, index: Int, depth: Int, isLast: Bool, trunks: [Bool], folded: Set<UUID>) -> [Row] {
        let isHabit = habits.contains(id)
        let under = isHabit ? [] : children(of: id)
        let isOpen = !under.isEmpty && !folded.contains(id)
        let row = Row(id: isHabit ? "\(parent?.uuidString ?? "")/\(id)" : id.uuidString, item: id, isHabit: isHabit, depth: depth,
                      parent: parent, index: index, isLast: isLast, trunks: trunks, count: under.count, isOpen: isOpen)
        guard isOpen else { return [row] }
        // A goal of its own has no trunk above it to carry on.
        let below = depth == 0 ? [] : trunks + [!isLast]
        return [row] + under.enumerated().flatMap { place, child in
            rows(child, parent: id, index: place, depth: depth + 1, isLast: place == under.count - 1, trunks: below, folded: folded)
        }
    }

    // MARK: - Moving

    /// Whether `id` may go under `parent`: never under itself or its own
    /// steps, and never past what fits.
    func canMove(_ id: UUID, under parent: UUID?) -> Bool {
        guard let parent else { return true }
        guard parent != id, !habits.contains(parent) else { return false }
        if habits.contains(id) { return true }
        var above: UUID? = parent
        while let current = above {
            if current == id { return false }
            above = parents[current]
        }
        return depth(of: parent) + 1 + height(of: id) <= Self.maxDepth
    }

    /// Whether landing at `place` would leave everything as it is.
    func isSame(_ id: UUID, from parent: UUID?, at place: Place) -> Bool {
        guard place.parent == parent else { return false }
        guard let index = place.index else { return true }
        let row = parent.map(children(of:)) ?? roots
        guard let now = row.firstIndex(of: id) else { return true }
        return index == now || index == now + 1
    }

    /// `row` with `id` in it at `index`, counted before it was taken out.
    static func placing(_ id: UUID, in row: [UUID], at index: Int) -> [UUID] {
        var row = row
        var index = min(max(index, 0), row.count)
        if let now = row.firstIndex(of: id) {
            row.remove(at: now)
            if now < index { index -= 1 }
        }
        row.insert(id, at: index)
        return row
    }

    // MARK: - Reading a drag

    /// The place a finger at `share` of the way down `row` means: its middle
    /// is "under this one", its edges the gaps before and after it.
    func place(for id: UUID, on row: Row, share: Double) -> Place? {
        let isHabit = habits.contains(id)
        let place: Place
        if isHabit || row.isHabit {
            // Habits come after a goal's steps, so only the goal matters.
            place = Place(parent: row.isHabit ? row.parent : row.item)
        } else if share < 0.25 {
            place = Place(parent: row.parent, index: row.index)
        } else if share > 0.78, row.depth > 0 || row.isOpen {
            place = row.isOpen ? Place(parent: row.item, index: 0) : Place(parent: row.parent, index: row.index + 1)
        } else {
            place = Place(parent: row.item)
        }
        return canMove(id, under: place.parent) ? place : nil
    }
}
