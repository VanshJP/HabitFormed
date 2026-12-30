import Foundation

/// Keys for the few things the app remembers that are not goals. There is no
/// settings screen: each is changed where it shows.
nonisolated enum Setting {
    static let reminderIsOn = "reminder.isOn"
    /// Minutes after midnight.
    static let reminderMinute = "reminder.minute"
    static let healthIsOn = "health.isOn"
    /// JSON of the people a card goes to.
    static let people = "share.people"
    /// When a card was last sent, as seconds since 1970. 0 is never.
    static let lastSent = "share.lastSent"
}
