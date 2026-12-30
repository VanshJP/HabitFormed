import Foundation

/// Keys for the few things the app remembers that are not goals. There is no
/// settings screen: each is changed where it shows.
nonisolated enum Setting {
    static let reminderIsOn = "reminder.isOn"
    /// Minutes after midnight.
    static let reminderMinute = "reminder.minute"
    static let healthIsOn = "health.isOn"
    /// JSON of the friends a card goes to. Nil until one is added here.
    static let chats = "share.chats"
}
