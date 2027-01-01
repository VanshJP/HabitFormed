import Foundation

nonisolated extension Calendar {
    /// Whole days from one day to another, whatever the hour.
    func days(from: Date, to: Date) -> Int {
        dateComponents([.day], from: startOfDay(for: from), to: startOfDay(for: to)).day ?? 0
    }
}

nonisolated extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}

nonisolated extension Date {
    /// "May 31", with the year once it is far enough to be in doubt.
    var dayName: String {
        let isFar = abs(timeIntervalSinceNow) > 300 * 86_400
        return formatted(isFar ? .dateTime.month(.wide).day().year() : .dateTime.month(.wide).day())
    }
}
