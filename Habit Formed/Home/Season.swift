import Foundation

nonisolated enum Season {
    /// The year a new goal is for: from November, the next one.
    static func upcoming(from date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return (parts.year ?? 0) + ((parts.month ?? 1) >= 11 ? 1 : 0)
    }

    /// The year Home is named for: that of the goal due soonest, never one
    /// already over.
    static func year(of climbs: [Climb], on date: Date, calendar: Calendar = .current) -> Int {
        let due = climbs.filter { !$0.isSummited }.map { calendar.component(.year, from: $0.summitOn) }.min()
        return max(due ?? upcoming(from: date, calendar: calendar), calendar.component(.year, from: date))
    }

    /// The next first of a month: a clean place to start.
    static func nextFirst(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .month, for: date)?.end ?? date
    }
}
