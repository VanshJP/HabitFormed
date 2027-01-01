import Foundation

nonisolated enum Season {
    /// The year a new goal is for: from November, the next one.
    static func upcoming(from date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return (parts.year ?? 0) + ((parts.month ?? 1) >= 11 ? 1 : 0)
    }
}
