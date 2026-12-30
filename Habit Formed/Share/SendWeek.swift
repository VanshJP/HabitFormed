import Foundation

/// When Home offers to send the week.
nonisolated enum SendWeek: Equatable, Sendable {
    case hidden
    case due
    /// Sent today, so the row stays, checked, until the week turns.
    case sent

    /// `lastSent` is seconds since 1970, and 0 is never.
    static func state(on now: Date, lastSent: Double, calendar: Calendar = .current) -> SendWeek {
        guard lastSent > 0,
              let week = calendar.dateInterval(of: .weekOfYear, for: now),
              let next = calendar.date(byAdding: .day, value: 1, to: now), next >= week.end
        else { return .hidden }
        let last = Date(timeIntervalSince1970: lastSent)
        if last < week.start { return .due }
        return calendar.isDate(last, inSameDayAs: now) ? .sent : .hidden
    }
}
