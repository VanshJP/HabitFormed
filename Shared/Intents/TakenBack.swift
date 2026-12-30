import Foundation

/// The days a step was taken back, so Apple Health does not check it again.
nonisolated enum TakenBack {
    private static let key = "health.takenBack"
    private static var defaults: UserDefaults { UserDefaults(suiteName: "group.com.vansh.Habit-Formed") ?? .standard }

    static func mark(_ goal: UUID, _ day: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return "\(goal.uuidString) \(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    static var all: Set<String> { Set(defaults.stringArray(forKey: key) ?? []) }

    static func add(_ goal: UUID, _ day: Date) {
        let new = mark(goal, day)
        let kept = (defaults.stringArray(forKey: key) ?? []).filter { $0 != new }
        // Health looks back a week, so only the latest matter.
        defaults.set(Array((kept + [new]).suffix(100)), forKey: key)
    }
}
