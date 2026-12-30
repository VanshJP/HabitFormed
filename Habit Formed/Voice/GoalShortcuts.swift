import AppIntents
import CoreSpotlight

struct GoalShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: LogIntent(),
                    phrases: ["Log \(\.$goal) in \(.applicationName)", "Log progress in \(.applicationName)"],
                    shortTitle: "Log", systemImageName: "checkmark.circle")
        AppShortcut(intent: TellIntent(),
                    phrases: ["Tell \(.applicationName)", "Tell \(.applicationName) what I did"],
                    shortTitle: "Tell", systemImageName: "text.bubble")
        AppShortcut(intent: ListenIntent(),
                    phrases: ["Talk to \(.applicationName)"],
                    shortTitle: "Speak", systemImageName: "mic.fill")
    }

    @MainActor private static var known: [String] = []

    /// Call at launch and after every write; it acts only when goals changed.
    @MainActor static func goalsChanged() {
        let goals = GoalEntity.all()
        let now = goals.map { "\($0.id) \($0.title)" }
        guard now != known else { return }
        known = now
        updateAppShortcutParameters()
        Task { try? await CSSearchableIndex.default().indexAppEntities(goals) }
    }
}
