import Foundation

// MARK: - Facts

/// What a goal's progress is worked out from, as plain values.
nonisolated struct GoalFacts: Sendable {
    var kind: GoalKind
    /// Where a number to reach started from; nil until it is known.
    var start: Double?
    var current: Double
    var target: Double
    var unit = ""
    /// The first day that counts: the day the goal was made, or January 1
    /// for a total Apple Health keeps for the whole year.
    var from: Date
    /// The day it is for, or the end of its year.
    var until: Date
    var isDone = false
}

/// How a goal stands against the calendar.
nonisolated enum GoalPace: Hashable, Sendable {
    /// Nothing to compare yet: a one-time goal, or one that has not started.
    case open
    case onPace
    case ahead(String)
    case behind(String)

    var isBehind: Bool {
        if case .behind = self { return true }
        return false
    }
}

// MARK: - Goal Math

/// Progress and pace for one goal. Pure, so `Scripts/check-goal-math.sh` can
/// run it.
nonisolated enum GoalMath {
    /// January 1 of `year` up to January 1 of the next.
    static func yearInterval(_ year: Int, calendar: Calendar = .current) -> DateInterval {
        let start = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? .distantPast
        let end = calendar.date(from: DateComponents(year: year + 1, month: 1, day: 1)) ?? .distantFuture
        return DateInterval(start: start, end: end)
    }

    static func days(from start: Date, to end: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: start, to: end).day ?? 0
    }

    /// The share of its time a goal has used by `today`, 0...1.
    static func elapsed(_ goal: GoalFacts, today: Date, calendar: Calendar = .current) -> Double {
        let total = days(from: goal.from, to: goal.until, calendar: calendar)
        guard total > 0 else { return today >= goal.until ? 1 : 0 }
        return clamp(Double(days(from: goal.from, to: today, calendar: calendar)) / Double(total))
    }

    /// How far along it is, 0...1.
    static func fill(_ goal: GoalFacts, today: Date, calendar: Calendar = .current) -> Double {
        if goal.isDone { return 1 }
        switch goal.kind {
        case .once:
            return 0
        case .count, .run:
            return goal.target > 0 ? clamp(goal.current / goal.target) : 0
        case .reach:
            guard let start = goal.start, start != goal.target else { return 0 }
            return clamp((goal.current - start) / (goal.target - start))
        case .average:
            // An average is never finished early: it fills as the year goes by.
            guard goal.target > 0 else { return 0 }
            return elapsed(goal, today: today, calendar: calendar) * clamp(goal.current / goal.target)
        }
    }

    /// Where the fill would be today if it all went evenly, or nil when there
    /// is nothing to compare with yet.
    static func expected(_ goal: GoalFacts, today: Date, calendar: Calendar = .current) -> Double? {
        guard !goal.isDone else { return nil }
        switch goal.kind {
        case .once, .run: return nil
        case .reach where goal.start == nil: return nil
        case .average where goal.current <= 0: return nil
        default: break
        }
        let share = elapsed(goal, today: today, calendar: calendar)
        return share > 0 ? share : nil
    }

    static func pace(_ goal: GoalFacts, today: Date, calendar: Calendar = .current) -> GoalPace {
        guard let expected = expected(goal, today: today, calendar: calendar) else { return .open }
        if goal.kind == .average {
            guard goal.current < goal.target else { return .onPace }
            return .behind(amount(goal.target - goal.current, of: goal))
        }
        let gap = expected - fill(goal, today: today, calendar: calendar)
        let units = gap * abs(goal.target - (goal.kind == .reach ? goal.start ?? 0 : 0))
        // Twenty books move a book at a time, so being half a book behind is
        // nothing; three million steps, or a weight, go by share.
        if goal.kind == .count, goal.target < 100 {
            if units >= 1 { return .behind(amount(units.rounded(.down), of: goal)) }
            if units <= -1 { return .ahead(amount((-units).rounded(.down), of: goal)) }
            return .onPace
        }
        if gap > 0.04 { return .behind(amount(units, of: goal)) }
        if gap < -0.06 { return .ahead(amount(-units, of: goal)) }
        return .onPace
    }

    // MARK: - Habits

    /// The share of a year's asks that makes a habit's year: eight in ten,
    /// so a missed day never puts the year out of reach.
    static let keptShare = 0.8

    /// A habit kept all year, as a goal that counts its days or weeks.
    static func habit(kept: Int, asks: Int, unit: String, from: Date, until: Date) -> GoalFacts {
        let target = max((Double(asks) * keptShare).rounded(.up), 1)
        return GoalFacts(kind: .count, current: Double(kept), target: target, unit: unit,
                         from: from, until: until, isDone: Double(kept) >= target)
    }

    /// The longest run of days in a row, from start-of-day dates.
    static func longestRun(_ days: some Sequence<Date>) -> Int {
        var best = 0, run = 0
        var next: Date?
        for day in days.sorted() {
            run = day == next ? run + 1 : 1
            best = max(best, run)
            next = day.nextDayStart
        }
        return best
    }

    // MARK: - Words

    static func amount(_ value: Double, of goal: GoalFacts) -> String {
        if goal.unit == "hours" { return (value * 60).minutesAsDuration }
        let number = number(value, span: abs(goal.target - (goal.start ?? 0)))
        if goal.unit == "%" { return number + "%" }
        guard !goal.unit.isEmpty else { return number }
        return "\(number) \(noun(goal.unit, for: value))"
    }

    /// "1.2M", "12.5k", "1,240", and one decimal only where the whole goal is
    /// small enough for it to matter (body fat, not books).
    static func number(_ value: Double, span: Double = 1000) -> String {
        let size = abs(value)
        func short(_ value: Double, _ digits: Int) -> String {
            value.formatted(.number.precision(.fractionLength(0...digits)))
        }
        if size >= 1_000_000 { return short(value / 1_000_000, 2) + "M" }
        if size >= 10_000 { return short(value / 1000, 1) + "k" }
        return short(value, span < 25 && value != value.rounded() ? 1 : 0)
    }

    /// "1 book", "2 books": only a plain plural loses its s.
    static func noun(_ unit: String, for value: Double) -> String {
        guard abs(value - 1) < 0.05, unit.hasSuffix("s"), !unit.hasSuffix("ss"), !unit.contains(" ") else { return unit }
        return String(unit.dropLast())
    }

    private static func clamp(_ value: Double) -> Double {
        value.isFinite ? min(max(value, 0), 1) : 0
    }
}
