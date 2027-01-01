import AppIntents
import CoreSpotlight

/// What Siri, Spotlight and Shortcuts offer with no setup.
struct AppShortcuts: AppShortcutsProvider {
    static let shortcutTileColor: ShortcutTileColor = .teal

    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: TellIntent(),
                    phrases: ["Tell \(.applicationName)", "Tell \(.applicationName) what I did"],
                    shortTitle: "Say what you did", systemImageName: "text.bubble")
        AppShortcut(intent: LogHabitTodayIntent(),
                    phrases: [
                        "Log \(\.$habit) in \(.applicationName)",
                        "Mark \(\.$habit) done in \(.applicationName)",
                        "I did \(\.$habit) in \(.applicationName)",
                        "Check off \(\.$habit) in \(.applicationName)",
                        "Log a habit in \(.applicationName)",
                    ],
                    shortTitle: "Log a habit", systemImageName: "checkmark.circle")
        AppShortcut(intent: LogIntent(),
                    phrases: ["Update \(\.$goal) in \(.applicationName)", "Update a goal in \(.applicationName)"],
                    shortTitle: "Update a goal", systemImageName: "target")
        AppShortcut(intent: AddHabitIntent(),
                    phrases: ["Add a habit in \(.applicationName)", "Add a habit to \(.applicationName)", "New habit in \(.applicationName)"],
                    shortTitle: "Add a habit", systemImageName: "plus.circle")
        AppShortcut(intent: TodayStatusIntent(),
                    phrases: [
                        "What\u{2019}s left in \(.applicationName)",
                        "What\u{2019}s left today in \(.applicationName)",
                        "How\u{2019}s my day in \(.applicationName)",
                    ],
                    shortTitle: "What\u{2019}s left today", systemImageName: "list.bullet.circle")
        AppShortcut(intent: ListenIntent(),
                    phrases: ["Talk to \(.applicationName)"],
                    shortTitle: "Speak", systemImageName: "mic.fill")
    }

    @MainActor private static var known: [String] = []

    /// At launch and after every write; it acts only when goals changed. Today does
    /// the same for habits.
    @MainActor static func goalsChanged() {
        let goals = GoalEntity.all()
        let now = goals.map { "\($0.id) \($0.title)" }
        guard now != known else { return }
        known = now
        updateAppShortcutParameters()
        Task { try? await CSSearchableIndex.default().indexAppEntities(goals) }
    }
}
