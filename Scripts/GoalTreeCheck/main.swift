import Foundation

// Checks the goal trees: what goes under what, loops and strays, the rows a
// page draws, and where a drag lands.

func check(_ isTrue: Bool, _ what: String, line: Int = #line) {
    guard !isTrue else { return }
    print("FAILED line \(line): \(what)")
    exit(1)
}

let ids = (0..<10).map { _ in UUID() }
let (users, release, film, press, beta, half, run, tiktok, piano, gone) =
    (ids[0], ids[1], ids[2], ids[3], ids[4], ids[5], ids[6], ids[7], ids[8], ids[9])
typealias Item = GoalTree.Item

// 10,000 users: release (beta first), film (fed by a habit), press.
let items = [
    Item(id: users, children: [release, film, press, gone]),
    Item(id: release, children: [beta]),
    Item(id: film, children: [tiktok]),
    Item(id: press),
    Item(id: beta),
    Item(id: half, children: [run]),
    Item(id: run, isHabit: true),
    Item(id: tiktok, isHabit: true),
    Item(id: piano, isHabit: true),
]
let tree = GoalTree(items: items)
check(tree.roots == [users, half], "two goals of their own")
check(tree.loose == [piano], "one habit on its own")
check(tree.children(of: users) == [release, film, press], "an id that is gone is skipped")
check(tree.steps(under: users) == [release, beta, film, press], "steps, however deep")

let rows = tree.rows()
check(rows.map(\.item) == [users, release, beta, film, tiktok, press, half, run], "rows read down each tree")
check(rows.map(\.depth) == [0, 1, 2, 1, 2, 1, 0, 1], "depths")
check(rows[2].trunks == [true], "the big goal's trunk runs on past a step's step")
check(rows[5].isLast && rows[5].trunks.isEmpty, "the last step ends the trunk")
check(Set(rows.map(\.id)).count == rows.count, "row ids are unique")
check(tree.rows(folded: [users]).map(\.item) == [users, half, run], "folding hides the steps")
check(tree.rows(folded: [users])[0].count == 3 && !tree.rows(folded: [users])[0].isOpen, "a folded goal still counts them")

// A habit can feed two goals; a goal is under one.
let shared = GoalTree(items: [Item(id: users, children: [run, press]), Item(id: half, children: [run, press]), Item(id: press), Item(id: run, isHabit: true)])
check(shared.children(of: users) == [run, press] && shared.children(of: half) == [run], "the first goal keeps the step, both keep the habit")
check(Set(shared.rows().map(\.id)).count == 5, "a habit twice is two rows")
check(shared.loose.isEmpty, "a held habit is not loose")

// Loops: nothing is lost, nothing repeats.
let loop = GoalTree(items: [Item(id: users, children: [release]), Item(id: release, children: [film]), Item(id: film, children: [users])])
check(loop.rows().map(\.item) == [users, release, film], "a loop is cut")
let own = GoalTree(items: [Item(id: users, children: [users, release, release]), Item(id: release)])
check(own.rows().map(\.item) == [users, release], "never under itself, never twice")

// Moving.
check(!tree.canMove(users, under: beta), "never under its own steps")
check(!tree.canMove(users, under: users), "never under itself")
check(!tree.canMove(press, under: run), "nothing goes under a habit")
check(tree.canMove(half, under: users) && tree.canMove(release, under: nil), "goals join and leave")
check(tree.canMove(piano, under: beta), "a habit feeds any goal")
let chain = (0..<6).map { _ in UUID() }
let deep = GoalTree(items: (0..<5).map { Item(id: chain[$0], children: $0 < 4 ? [chain[$0 + 1]] : []) } + [Item(id: chain[5])])
check(deep.rows().last?.depth == nil || deep.rows().map(\.depth).max() == 4, "five levels")
check(!deep.canMove(chain[5], under: chain[4]), "no deeper than fits")
check(deep.canMove(chain[5], under: chain[3]), "as deep as fits")
check(!deep.canMove(chain[0], under: chain[5]), "its own steps count")

check(GoalTree.placing(press, in: [release, film, press], at: 0) == [press, release, film], "up")
check(GoalTree.placing(release, in: [release, film, press], at: 3) == [film, press, release], "down to the end")
check(GoalTree.placing(release, in: [release, film, press], at: 2) == [film, release, press], "down by one")
check(GoalTree.placing(half, in: [release, film], at: 1) == [release, half, film], "in from elsewhere")
check(GoalTree.placing(half, in: [], at: 9) == [half], "past the end")

check(tree.isSame(film, from: users, at: .init(parent: users, index: 1)), "its own gap")
check(tree.isSame(film, from: users, at: .init(parent: users, index: 2)), "the gap after it")
check(!tree.isSame(film, from: users, at: .init(parent: users, index: 0)), "a real move")
check(!tree.isSame(film, from: users, at: .init(parent: nil, index: 0)), "out to its own")

// Reading a finger.
check(tree.place(for: half, on: rows[1], share: 0.5) == .init(parent: release), "the middle is under it")
check(tree.place(for: half, on: rows[1], share: 0.1) == .init(parent: users, index: 0), "the top is before it")
check(tree.place(for: press, on: rows[1], share: 0.9) == .init(parent: release, index: 0), "the foot of an open step is its first")
check(tree.place(for: half, on: rows[5], share: 0.9) == .init(parent: users, index: 3), "the foot of a plain step is after it")
check(tree.place(for: half, on: rows[0], share: 0.1) == .init(parent: nil, index: 0), "over a big goal is before it")
check(tree.place(for: piano, on: rows[4], share: 0.5) == .init(parent: film), "a habit on a habit joins its goal")
check(tree.place(for: piano, on: rows[1], share: 0.1) == .init(parent: release), "a habit only picks a goal")
check(tree.place(for: users, on: rows[2], share: 0.5) == nil, "nowhere under itself")

// Any lists at all make a forest: every goal once, no more.
var random = SystemRandomNumberGenerator()
for _ in 0..<3000 {
    let ids = (0..<8).map { _ in UUID() }
    let items = ids.enumerated().map { place, id in
        Item(id: id, isHabit: place > 5, children: (0..<Int.random(in: 0...4, using: &random)).map { _ in ids.randomElement(using: &random)! })
    }
    let tree = GoalTree(items: items)
    let goals = tree.rows().filter { !$0.isHabit }.map(\.item)
    check(goals.count == 6 && Set(goals).count == 6, "every goal is somewhere, once")
    check(Set(tree.rows().map(\.id)).count == tree.rows().count, "row ids stay unique")
    check(Set(tree.rows().filter(\.isHabit).map(\.item)).isDisjoint(with: tree.loose), "a habit is held or loose")
}
print("Goal trees: all checks passed")
