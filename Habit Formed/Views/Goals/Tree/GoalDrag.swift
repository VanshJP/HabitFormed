import SwiftUI

/// A goal or habit in hand on the Goals page: what it is, where the finger
/// is, and where letting go would put it. Nothing on the page moves until
/// then, so every target stays where it was aimed at.
@Observable
final class GoalDrag {
    /// What was picked up.
    struct Held: Equatable {
        let id: UUID
        let isHabit: Bool
        /// The goal it was under.
        let parent: UUID?
        let title: String
        let symbol: String
        let color: Color
    }

    /// Where the line showing a landing place is drawn.
    enum Mark: Equatable {
        case under
        case before
        case after
    }

    private(set) var held: Held?
    private(set) var finger: CGPoint = .zero
    private(set) var place: GoalTree.Place?
    /// The row the landing place is drawn on, and how.
    private(set) var markedRow: GoalTree.Row.ID?
    private(set) var mark: Mark?
    /// Over the zone at the foot that takes it off its goal.
    private(set) var isOverExit = false

    @ObservationIgnored private var tree = GoalTree(items: [])
    @ObservationIgnored private var rows: [GoalTree.Row] = []
    /// Goals nothing can be put under: a run is kept by its own habit.
    @ObservationIgnored private var closed: Set<UUID> = []
    @ObservationIgnored var frames: [String: CGRect] = [:]
    /// The exit's place on the screen.
    @ObservationIgnored var exitFrame: CGRect = .zero
    @ObservationIgnored private(set) var screenY: CGFloat = 0
    @ObservationIgnored private var liftedY: CGFloat = 0
    /// Carried far enough to mean it, rather than held where it was.
    @ObservationIgnored private(set) var hasTravelled = false

    @ObservationIgnored private var letGo: ContinuousClock.Instant?

    var isActive: Bool { held != nil }

    /// The button under the finger still hears it lift as a tap, right before
    /// or right after the drop. That one is not meant.
    var hidesTap: Bool { isActive || letGo.map { $0.duration(to: .now) < .milliseconds(300) } ?? false }

    func row(at point: CGPoint) -> GoalTree.Row.ID? {
        frames.first { $0.value.contains(point) }?.key
    }

    func lift(_ held: Held, tree: GoalTree, rows: [GoalTree.Row], closed: Set<UUID>, at point: HoldAndDrag.Point) {
        self.tree = tree
        self.rows = rows
        self.closed = closed
        self.held = held
        liftedY = point.screen.y
        hasTravelled = false
        move(to: point)
    }

    func move(to point: HoldAndDrag.Point) {
        guard held != nil else { return }
        finger = point.content
        screenY = point.screen.y
        if abs(screenY - liftedY) > 40 { hasTravelled = true }
        let over = held?.parent != nil && exitFrame.insetBy(dx: -8, dy: -8).contains(point.screen)
        if over != isOverExit { isOverExit = over }
        aim()
    }

    /// The page scrolled under a still finger.
    func scrolled(by distance: CGFloat) {
        guard held != nil else { return }
        finger.y += distance
        aim()
    }

    func drop() {
        letGo = .now
        held = nil
        place = nil
        markedRow = nil
        mark = nil
        isOverExit = false
    }

    // MARK: - Aiming

    private func aim() {
        guard let held else { return }
        let next = isOverExit ? (GoalTree.Place(), nil, nil) : target(for: held)
        guard next.0 != place || next.1 != markedRow || next.2 != mark else { return }
        place = next.0
        markedRow = next.1
        mark = next.2
        if next.0 != nil { Haptics.selection() }
    }

    private func target(for held: Held) -> (GoalTree.Place?, GoalTree.Row.ID?, Mark?) {
        guard let row = rows.first(where: { row in
            frames[row.id].map { $0.minY <= finger.y && finger.y < $0.maxY } ?? false
        }), let frame = frames[row.id] else {
            // Past the last tree a goal stands on its own.
            guard !held.isHabit, let last = rows.last, let end = frames[last.id], finger.y >= end.maxY else { return (nil, nil, nil) }
            return mark(GoalTree.Place(index: tree.roots.count), on: last, as: .after, for: held)
        }
        guard let place = tree.place(for: held.id, on: row, share: (finger.y - frame.minY) / max(frame.height, 1)),
              place.parent.map({ !closed.contains($0) }) ?? true else { return (nil, nil, nil) }
        // A habit aimed at another habit lands on the goal above them both.
        let on = held.isHabit && row.isHabit ? rows.first { $0.item == row.parent && !$0.isHabit } ?? row : row
        let mark: Mark = place.parent == on.item ? .under : place.index == row.index ? .before : .after
        return self.mark(place, on: on, as: mark, for: held)
    }

    /// Nothing, when letting go there would change nothing.
    private func mark(_ place: GoalTree.Place, on row: GoalTree.Row, as mark: Mark, for held: Held) -> (GoalTree.Place?, GoalTree.Row.ID?, Mark?) {
        tree.isSame(held.id, from: held.parent, at: place) ? (nil, nil, nil) : (place, row.id, mark)
    }

    /// Where the branch to the finger grows from: the circle of the goal it
    /// would go under, or the foot of its card.
    var root: CGPoint? {
        guard let parent = place?.parent, let row = rows.first(where: { $0.item == parent && !$0.isHabit }),
              let frame = frames[row.id] else { return nil }
        return row.depth == 0
            ? CGPoint(x: TreeLayout.page.trunk(1), y: frame.maxY)
            : CGPoint(x: TreeLayout.page.center(row.depth), y: frame.midY + TreeLayout.page.node / 2)
    }
}
