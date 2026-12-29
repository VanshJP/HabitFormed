import Foundation

/// Builds a year's plan from live habits and goals.
enum YearPlanBuilder {
    static func plan(year: Int, goals: [YearGoal], habits: [Habit], today: Date) -> YearPlan {
        let bounds = GoalMath.yearInterval(year)
        let goals = goals.filter { $0.year == year }.sorted {
            $0.sortOrder == $1.sortOrder ? $0.createdAt < $1.createdAt : $0.sortOrder < $1.sortOrder
        }
        let dates = datesAbove(goals)
        var items = goals.map { goal in
            let run = goal.kind == .run ? longestRun(of: goal, habits: habits) : 0
            return item(goal, facts: goal.facts(today: today, parentDate: dates[goal.id], run: run), today: today)
        }
        for habit in habits where habit.createdAt < bounds.end {
            if let ended = habit.endedOn, ended < bounds.start { continue }
            items.append(item(habit, bounds: bounds, today: today))
        }
        return YearPlan(year: year, items: items)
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

    /// The nearest day above each step, which a number to reach aims for.
    private static func datesAbove(_ goals: [YearGoal]) -> [UUID: Date] {
        let tree = GoalTree(items: goals.map { GoalTree.Item(id: $0.id, children: $0.stackIDs) })
        let own = Dictionary(goals.map { ($0.id, $0.targetDate) }, uniquingKeysWith: { first, _ in first })
        var dates: [UUID: Date] = [:]
        for goal in goals {
            var above = tree.parent(of: goal.id)
            while let id = above {
                if let date = own[id] ?? nil { dates[goal.id] = date; break }
                above = tree.parent(of: id)
            }
        }
        return dates
    }

    private static func item(_ goal: YearGoal, facts: GoalFacts, today: Date) -> GoalItem {
        GoalItem(
            id: goal.id, isHabit: false, title: goal.title, symbol: goal.symbol, colorHex: goal.colorHex, kind: goal.kind,
            current: facts.current, target: facts.target, start: facts.start, from: facts.from, unit: facts.unit, health: goal.healthSource,
            date: goal.targetDate, children: goal.stackIDs + goal.habitIDs, isDone: facts.isDone,
            fill: GoalMath.fill(facts, today: today), expected: GoalMath.expected(facts, today: today), pace: GoalMath.pace(facts, today: today)
        )
    }

    /// A habit's year: the days (or weeks) kept, out of eight in ten asked.
    private static func item(_ habit: Habit, bounds: DateInterval, today: Date) -> GoalItem {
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
        return GoalItem(
            id: habit.id, isHabit: true, title: habit.title, symbol: habit.symbol, colorHex: habit.colorHex, kind: .count,
            current: facts.current, target: facts.target, start: nil, from: from, unit: unit, health: .none, date: nil, children: [],
            isDone: facts.isDone, fill: GoalMath.fill(facts, today: today), expected: GoalMath.expected(facts, today: today),
            pace: GoalMath.pace(facts, today: today)
        )
    }
}
