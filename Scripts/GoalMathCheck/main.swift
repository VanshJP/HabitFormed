import Foundation

var failures = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String) { if !ok { failures += 1; print("WRONG  \(what())") } }
var cal = Calendar.current
func day(_ month: Int, _ day: Int, _ year: Int = 2027) -> Date { cal.date(from: DateComponents(year: year, month: month, day: day))! }
let year = GoalMath.yearInterval(2027)
func goal(_ kind: GoalKind, _ start: Double? = nil, _ now: Double, _ target: Double, _ unit: String = "", from: Date = day(1, 1), until: Date? = nil, done: Bool = false) -> GoalFacts {
    GoalFacts(kind: kind, start: start, current: now, target: target, unit: unit, from: from, until: until ?? year.end, isDone: done)
}
func pace(_ goal: GoalFacts, _ today: Date) -> GoalPace { GoalMath.pace(goal, today: today) }

// Totals go evenly through the year, a whole book at a time.
check(pace(goal(.count, 0, 6, 20, "books"), day(5, 1)) == .onPace, "6 of 20 books on May 1")
check(pace(goal(.count, 0, 4, 20, "books"), day(5, 1)) == .behind("2 books"), "4 of 20 books on May 1: \(pace(goal(.count, 0, 4, 20, "books"), day(5, 1)))")
check(pace(goal(.count, 0, 9, 20, "books"), day(5, 1)) == .ahead("2 books"), "9 of 20 books on May 1")
check(pace(goal(.count, 0, 5, 20, "books"), day(5, 1)) == .behind("1 book"), "one book, said as one")
check(pace(goal(.count, 0, 1_000_000, 3_000_000, "steps"), day(5, 1)) == .onPace, "a million steps by May 1")

// A goal made in May has not been missed since January.
let fresh = goal(.count, 0, 0, 12, "hikes", from: day(5, 1))
check(pace(fresh, day(5, 1)) == .open, "made today, nothing to compare")
check(pace(fresh, day(5, 20)) == .onPace, "three weeks in, none of 12 is fine")
check(pace(fresh, day(9, 1)).isBehind, "four months in, none of 12 is not")

// Down as well as up, and toward the day it is for.
let fat = { (now: Double) in goal(.reach, 20, now, 15, "%", until: day(9, 18)) }
check(abs(GoalMath.fill(fat(17.5), today: day(5, 1)) - 0.5) < 0.001, "halfway down")
check(pace(fat(18.4), day(5, 1)) == .behind("0.7%"), "18.4% on May 1: \(pace(fat(18.4), day(5, 1)))")
check(pace(fat(17), day(5, 1)) == .ahead("0.7%"), "17% on May 1: \(pace(fat(17), day(5, 1)))")
check(GoalMath.fill(fat(22), today: day(5, 1)) == 0, "going the wrong way is empty, not negative")
check(pace(goal(.reach, nil, 0, 225, "lb"), day(5, 1)) == .open, "no start yet, so no pace")
check(GoalMath.fill(goal(.reach, 225, 225, 225), today: day(5, 1)).isFinite, "start equal to target")

// An average is not finished because one night was good.
let sleep = goal(.average, nil, 7.1, 7, "hours")
check(GoalMath.fill(sleep, today: day(1, 3)) < 0.01, "7.1 hours on Jan 3 is not a full square")
check(pace(sleep, day(5, 1)) == .onPace, "holding the average")
check(pace(goal(.average, nil, 6.5, 7, "hours"), day(5, 1)) == .behind("30m"), "half an hour short: \(pace(goal(.average, nil, 6.5, 7, "hours"), day(5, 1)))")
check(pace(goal(.average, nil, 0, 7, "hours"), day(5, 1)) == .open, "no nights yet")

// A run counts days in a row, never scattered ones.
let run = (0..<12).map { day(3, 1).adding(days: $0) }, scattered = (0..<30).map { day(1, 1).adding(days: $0 * 3) }
check(GoalMath.longestRun(run.map(\.startOfDay)) == 12, "12 in a row")
check(GoalMath.longestRun(scattered.map(\.startOfDay)) == 1, "30 scattered days are not a run")
check(GoalMath.longestRun([]) == 0, "no days")

// A habit fills at eight in ten, so misses are fine.
let habit = GoalMath.habit(kept: 97, asks: 365, unit: "days", from: day(1, 1), until: year.end)
check(habit.target == 292, "292 of 365 days fills it, got \(habit.target)")
check(pace(habit, day(5, 1)) == .onPace, "97 days by May 1")
check(GoalMath.habit(kept: 42, asks: 52, unit: "weeks", from: day(1, 1), until: year.end).isDone, "42 of 52 weeks is done")

// Before its year starts, nothing is owed.
check(pace(goal(.count, 0, 0, 20, "books"), day(12, 29, 2026)) == .open, "planning in December")
check(GoalMath.fill(goal(.once, nil, 0, 1, done: true), today: day(5, 1)) == 1, "done is full")

// The board, for anyone.
for count in 0...40 {
    let shape = BoardShape(count: count)
    let held = shape.places.compactMap { $0 }
    check(held == Array(0..<count), "\(count) goals keep their order")
    if count < 24 { check(shape.nextPlace != nil, "\(count) goals leave a place for the next") }
    check(shape.places.count % shape.columns == 0, "\(count) goals fill whole rows")
    if count <= 25 { check(shape.places.count == shape.columns * shape.columns, "\(count) goals make a square") }
}
check([0, 3, 4, 8, 9, 15, 16, 24, 25, 30].map { BoardShape(count: $0).columns } == [2, 2, 3, 3, 4, 4, 5, 5, 5, 5], "how it grows")
check(BoardShape(count: 24).places[12] == nil, "24 goals leave the middle free")
check(BoardShape(count: 24).isCard && !BoardShape(count: 23).isCard && BoardShape(count: 25).isCard && !BoardShape(count: 26).isCard, "when it is a full card")
let card = BoardShape(count: 24)
let across: Set<Int> = [10, 11, 12]          // the middle row's goals but one, round the free middle
let lines = card.lines { across.contains($0) }
check(lines.made.isEmpty && lines.near?.missing == 14, "one square from the middle row: \(String(describing: lines.near))")
check(card.lines { _ in true }.made.count == 12, "a full card is twelve lines")
check(BoardShape(count: 9).lines { _ in true }.made.isEmpty, "no lines off a full card")

print(failures == 0 ? "goal math and board shapes hold" : "\(failures) wrong")
exit(failures == 0 ? 0 : 1)
