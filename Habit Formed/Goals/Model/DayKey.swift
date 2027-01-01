import Foundation

/// A calendar day as a number, 20270531. May 31 stays May 31 wherever you
/// travel, which midnight at home does not.
enum DayKey {
    private static var dates: [Int: Date] = [:]
    private static var zone = Calendar.current.timeZone

    static func key(_ date: Date, in zone: TimeZone = Calendar.current.timeZone) -> Int {
        let parts = calendar(zone).dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    /// The start of that day, here.
    static func date(_ key: Int, in zone: TimeZone = Calendar.current.timeZone) -> Date {
        if zone != self.zone { (dates, self.zone) = ([:], zone) }
        if let date = dates[key] { return date }
        let calendar = calendar(zone)
        let parts = DateComponents(year: key / 10_000, month: key / 100 % 100, day: key % 100, hour: 12)
        let date = calendar.startOfDay(for: calendar.date(from: parts) ?? .distantPast)
        dates[key] = date
        return date
    }

    private static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }
}
