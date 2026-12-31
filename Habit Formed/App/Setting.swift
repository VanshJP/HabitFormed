import Foundation

/// Keys for the few things the app remembers that are not goals. There is no
/// settings screen: each is changed where it shows.
nonisolated enum Setting {
    static let reminderIsOn = "reminder.isOn"
    /// Minutes after midnight.
    static let reminderMinute = "reminder.minute"
    /// Workouts and mindful minutes were asked for, and weight and body fat.
    static let healthIsOn = "health.isOn"
    static let healthBodyIsOn = "health.body.isOn"
    /// A goal that Apple Health took over the line, until Home has shown it.
    static let reached = "home.reached"
    /// JSON of the friends a card goes to. Nil until one is added here.
    static let chats = "share.chats"
}
