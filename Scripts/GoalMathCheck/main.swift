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
check(GoalMath.fill(sleep, today: day(1, 3)) < 0.01, "7.1 hours on Jan 3 does not fill the year")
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

print(failures == 0 ? "goal math holds" : "\(failures) wrong")
exit(failures == 0 ? 0 : 1)
