import Foundation

/// The year since you began, a day at a time.
nonisolated struct Year: Equatable, Sendable {
    /// How many steps each of its days holds.
    var days: [Int]
    /// The place of today among them.
    var today: Int
    /// How many goals they were for.
    var goals = 1

    var total: Int { days.reduce(0, +) }
    /// What today added.
    var added: Int { days[safe: today] ?? 0 }

    /// Beside a run and a scale, "steps" alone would be the ones a watch counts.
    var words: String { "\(total == 1 ? "step" : "steps") toward your \(goals == 1 ? "goal" : "goals")" }

    static let length = 365
}

nonisolated extension [Climb] {
    /// The year of one goal and of all that is for it. The days its number was
    /// given are days of it as well.
    func year(of goal: Climb, on date: Date, calendar: Calendar = .current) -> Year {
        ([goal] + parts(of: goal.id)).year(on: date, and: goal.isOnlyNumber ? goal.readings.map(\.at) : [], calendar: calendar)
    }

    /// Counted from the first day of the first goal, and round again each year
    /// after, so nothing is swept away on a January first.
    func year(on date: Date, and others: [Date] = [], calendar: Calendar = .current) -> Year {
        let today = calendar.startOfDay(for: date)
        let steps = flatMap(\.steps).map(\.day) + others.map { calendar.startOfDay(for: $0) }
        let first = Swift.min(steps.min() ?? today, map(\.startsOn).min() ?? today, today)
        let gone = calendar.days(from: first, to: today) / Year.length * Year.length
        let start = calendar.date(byAdding: .day, value: gone, to: calendar.startOfDay(for: first)) ?? first
        var days = Array<Int>(repeating: 0, count: Year.length)
        for step in steps {
            let day = calendar.days(from: start, to: step)
            if days.indices.contains(day) { days[day] += 1 }
        }
        return Year(days: days, today: calendar.days(from: start, to: today), goals: count)
    }
}
