import AppIntents
import Foundation
import WidgetKit

/// The widget's log button from iOS 27, which says by `allowedExecutionTargets` that it
/// runs in the app. After a `LiveActivityIntent` the system waits three seconds for a
/// Live Activity, and the widget is not drawn again until it has.
@available(iOS 27, *)
struct PressHabitIntent: AppIntent {
    static let title: LocalizedStringResource = "Log habit"
    static let isDiscoverable = false
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Habit") var habitID: String
    @Parameter(title: "Day") var day: Date

    init() {}

    init(habitID: UUID, day: Date) { (self.habitID, self.day) = (habitID.uuidString, day) }

    @MainActor func perform() async throws -> some IntentResult {
        await LogHabitIntent.log(habitID, on: day)
        return .result()
    }
}

/// The same before iOS 27. It queues the log in the App Group and marks the
/// habit done in the snapshot, so the widget updates at once whichever process
/// runs it. As a `LiveActivityIntent` it runs in the app's process (launched in
/// the background when closed), where `writeInApp` writes the log and rebuilds
/// reminders right away, so one due later today stays quiet. Should the
/// widget's process run it instead, the app writes the queue when next active.
struct LogHabitIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Log habit"
    static var isDiscoverable: Bool = false

    /// Set by the app at launch; nil in the widget's process.
    @MainActor static var writeInApp: (() async -> Void)?

    @Parameter(title: "Habit")
    var habitID: String

    @Parameter(title: "Day")
    var day: Date

    init() {}

    init(habitID: UUID, day: Date) {
        self.habitID = habitID.uuidString
        self.day = day
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        await Self.log(habitID, on: day)
        return .result()
    }

    @MainActor static func log(_ habitID: String, on day: Date) async {
        guard let id = UUID(uuidString: habitID) else { return }
        WidgetStore.queue(PendingWidgetLog(habitID: id, day: day, tappedAt: Date()))
        WidgetCenter.shared.reloadAllTimelines()
        // Awaited, so iOS keeps the app awake until the log is written.
        await writeInApp?()
    }
}
