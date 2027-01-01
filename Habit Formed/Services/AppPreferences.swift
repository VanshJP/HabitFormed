import Foundation

/// `UserDefaults` keys for app preferences. Preferences only: habit data
/// lives in SwiftData.
nonisolated enum AppPreferences {
    /// Plays the chime when a habit is logged. Defaults to on.
    static let logSound = "pref.logSound"
    /// `TodayLayout` raw value: tiles or rows.
    static let todayLayout = "pref.todayLayout"
    /// `Backdrop` raw value: what is behind Today and the goals.
    static let backdrop = "pref.backdrop"
    /// The name printed on daily report cards so a forwarded card still says
    /// whose day it was.
    static let reporterName = "report.name"
    /// Report choices, kept so the next report starts the same way.
    static let reportHiddenHabits = "report.hiddenHabits"
    static let reportShowStreaks = "report.showStreaks"
    static let reportShowNotes = "report.showNotes"
    /// `ReportMetric` raw values, comma-joined: the Health numbers on the card.
    static let reportMetrics = "report.metrics"
    /// The switches `reportMetrics` replaced, read only for its default.
    static let reportShowCalories = "report.showCalories"
    static let reportShowActivity = "report.showActivity"
    /// Evening nudge to send the day's report.
    static let reportReminderEnabled = "report.reminder.enabled"
    static let reportReminderHour = "report.reminder.hour"
    static let reportReminderMinute = "report.reminder.minute"
    /// Sunday evening nudge to send the week's recap.
    static let recapReminderEnabled = "recap.reminder.enabled"
    static var isLogSoundOn: Bool {
        UserDefaults.standard.object(forKey: logSound) as? Bool ?? true
    }
}

/// How Today lays out its habits.
nonisolated enum TodayLayout: String, CaseIterable, Identifiable, Sendable {
    /// The two-column grid of tiles.
    case tiles
    /// One compact row per habit, so more fit on screen.
    case rows

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tiles: return "Tiles"
        case .rows: return "Rows"
        }
    }
}
