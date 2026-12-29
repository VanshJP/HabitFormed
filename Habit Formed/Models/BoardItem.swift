import SwiftUI

/// One square of a year's board, as a plain value: a goal, or a habit kept
/// all year that no goal already covers. Every board (the page, the picker,
/// the card you send) draws these.
nonisolated struct BoardItem: Identifiable, Hashable, Sendable {
    let id: UUID
    let isHabit: Bool
    let title: String
    let symbol: String
    let colorHex: String
    let kind: GoalKind
    let current: Double
    let target: Double
    let start: Double?
    /// The first day that counts.
    let from: Date
    let unit: String
    let health: GoalHealthSource
    /// The day it is for, when it has one of its own.
    let date: Date?
    let stack: [UUID]
    let habitIDs: [UUID]
    let isDone: Bool
    let fill: Double
    /// Where the fill would be today if it went evenly.
    let expected: Double?
    let pace: GoalPace

    var color: Color { Color(hex: colorHex) }

    /// Done, or how it stands: "On pace", "0.4% behind", "Any time this year".
    func status(today: Date) -> String {
        if isDone { return "Done" }
        if kind == .reach, start == nil { return "Where are you now?" }
        if kind != .once, from > today, current == 0 || pace == .open {
            return "Starts " + from.formatted(.dateTime.month(.abbreviated).day())
        }
        if kind == .once {
            guard let date else { return "Any time this year" }
            let days = GoalMath.days(from: today.startOfDay, to: date)
            switch days {
            case 0: return "Today"
            case 1: return "Tomorrow"
            case 2...: return "In \(days) days"
            default: return "Was " + date.formatted(.dateTime.month(.abbreviated).day())
            }
        }
        switch pace {
        case .open:
            if kind == .run { return current > 0 ? "Keep going" : "Starts today" }
            return health != .none && current == 0 ? "Waiting for Apple Health" : "Starts today"
        case .onPace: return "On pace"
        case .ahead(let by): return "\(by) ahead"
        case .behind(let by): return "\(by) behind"
        }
    }

    /// The number the square is about, and what it is out of.
    var value: (number: String, of: String) {
        let span = abs(target - (start ?? 0))
        func short(_ value: Double) -> String {
            if unit == "hours" { return (value * 60).minutesAsDuration }
            return GoalMath.number(value, span: span) + (unit == "%" ? "%" : "")
        }
        let noun = unit == "%" || unit == "hours" || unit.isEmpty ? "" : " " + unit
        switch kind {
        case .once: return ("", "")
        case .count: return (short(current), "of \(short(target))\(noun)")
        case .run: return (short(current), "of \(short(target)) days in a row")
        case .average: return current > 0 ? (short(current), "holding \(short(target))\(noun)") : (short(target), "\(noun) to hold".trimmingCharacters(in: .whitespaces))
        case .reach: return start == nil ? (short(target), "\(noun) to reach".trimmingCharacters(in: .whitespaces)) : (short(current), "going to \(short(target))\(noun)")
        }
    }

    /// For VoiceOver: name, number, then how it stands.
    func spoken(today: Date) -> String {
        let value = value
        let number = kind == .once ? "" : ", \(value.number) \(value.of)"
        let status = status(today: today)
        return title + number + ", " + status.prefix(1).lowercased() + status.dropFirst()
    }
}

/// Builds a year's squares from live habits and goals.
enum BoardBuilder {
    static func items(year: Int, goals: [YearGoal], habits: [Habit], today: Date) -> [BoardItem] {
        let bounds = GoalMath.yearInterval(year)
        let goals = goals.filter { $0.year == year }
        let covered = Set(goals.flatMap(\.habitIDs))
        var parentDate: [UUID: Date] = [:]
        for goal in goals {
            guard let date = goal.targetDate else { continue }
            for id in goal.stackIDs { parentDate[id] = min(date, parentDate[id] ?? date) }
        }
        let ids = Set(goals.map(\.id) + habits.map(\.id))

        var items = goals.map { goal in
            let run = goal.kind == .run ? longestRun(of: goal, habits: habits) : 0
            return (goal.createdAt, item(goal, facts: goal.facts(today: today, parentDate: parentDate[goal.id], run: run), known: ids, today: today))
        }
        for habit in habits where !covered.contains(habit.id) && habit.createdAt < bounds.end {
            if let ended = habit.endedOn, ended < bounds.start { continue }
            items.append((habit.createdAt, item(habit, bounds: bounds, today: today)))
        }
        return items.sorted { $0.0 < $1.0 }.map(\.1)
    }

    /// The year to plan: this one, or the next once December comes and this
    /// one never had a goal.
    static func currentYear(goals: [YearGoal], today: Date) -> Int {
        let parts = Calendar.current.dateComponents([.year, .month], from: today)
        let year = parts.year ?? 0
        return parts.month == 12 && !goals.contains { $0.year == year } ? year + 1 : year
    }

    static func longestRun(of goal: YearGoal, habits: [Habit]) -> Int {
        guard let id = goal.habitIDs.first, let habit = habits.first(where: { $0.id == id }) else { return 0 }
        return GoalMath.longestRun(habit.track.logDays)
    }

    private static func item(_ goal: YearGoal, facts: GoalFacts, known: Set<UUID>, today: Date) -> BoardItem {
        BoardItem(
            id: goal.id, isHabit: false, title: goal.title, symbol: goal.symbol, colorHex: goal.colorHex, kind: goal.kind,
            current: facts.current, target: facts.target, start: facts.start, from: facts.from, unit: facts.unit, health: goal.healthSource,
            date: goal.targetDate, stack: goal.stackIDs.filter(known.contains), habitIDs: goal.habitIDs, isDone: facts.isDone,
            fill: GoalMath.fill(facts, today: today), expected: GoalMath.expected(facts, today: today), pace: GoalMath.pace(facts, today: today)
        )
    }

    /// A habit's year: the days (or weeks) kept, out of eight in ten asked.
    private static func item(_ habit: Habit, bounds: DateInterval, today: Date) -> BoardItem {
        let track = habit.track
        let from = max(bounds.start, track.firstDay)
        let until = habit.endedOn.map { min($0.nextDayStart, bounds.end) } ?? bounds.end
        let days = max(GoalMath.days(from: from, to: until), 1)
        let logs = track.logDays.filter { $0 >= bounds.start && $0 < bounds.end }
        let kept: Int, asks: Int, unit: String
        switch habit.frequency {
        case .daily:
            (kept, asks, unit) = (logs.count, days, "days")
        case .interval:
            (kept, asks, unit) = (logs.count, max(days / max(habit.intervalDays, 1), 1), "times")
        case .weekly:
            // A health habit logs once, when its week's total is met.
            let need = habit.trackKind == .health ? 1 : max(habit.weeklyTarget, 1)
            let first = Date.startOfWeek(for: from)
            let weeks = Dictionary(grouping: logs) { Int(($0.timeIntervalSince(first) / 604_800 + 0.01).rounded(.down)) }
            (kept, asks, unit) = (weeks.values.filter { $0.count >= need }.count, max(days / 7, 1), "weeks")
        }
        let facts = GoalMath.habit(kept: kept, asks: asks, unit: unit, from: from, until: until)
        return BoardItem(
            id: habit.id, isHabit: true, title: habit.title, symbol: habit.symbol, colorHex: habit.colorHex, kind: .count,
            current: facts.current, target: facts.target, start: nil, from: from, unit: unit, health: .none, date: nil, stack: [], habitIDs: [],
            isDone: facts.isDone, fill: GoalMath.fill(facts, today: today), expected: GoalMath.expected(facts, today: today),
            pace: GoalMath.pace(facts, today: today)
        )
    }
}
