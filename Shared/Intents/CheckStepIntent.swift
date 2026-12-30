import AppIntents
import os

/// The widget's instrument, pressed. A `LiveActivityIntent` so it runs in the app's
/// process, where there is one writer and the reminder can be rebuilt.
struct CheckStepIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Check off a step"
    static let isDiscoverable = false

    @Parameter(title: "Goal") var goalID: String
    @Parameter(title: "Step") var legID: String
    /// What to make it, so a second tap on a stale widget changes nothing.
    @Parameter(title: "Done") var done: Bool

    /// The app fills this in, so what is pressed here can be undone there. It
    /// always runs in the app; the widget only needs it to build.
    @MainActor static var write: (_ goal: UUID, _ leg: UUID, _ done: Bool) -> Void = { _, _, _ in }

    init() {}

    init(goal: UUID, leg: UUID, done: Bool) {
        goalID = goal.uuidString
        legID = leg.uuidString
        self.done = done
    }

    @MainActor func perform() async throws -> some IntentResult {
        Logger(subsystem: "com.vansh.Habit-Formed", category: "widget")
            .notice("Check from the widget, in \(ProcessInfo.processInfo.processName, privacy: .public)")
        guard let goalID = UUID(uuidString: goalID), let legID = UUID(uuidString: legID),
              let goal = Store.goal(goalID) else { return .result() }
        let isDone = (goal.steps ?? []).contains { $0.legID == legID && $0.dayKey == DayKey.key(.now) }
        if done != isDone { Self.write(goalID, legID, done) }
        await AfterWrite.finish()
        return .result()
    }
}
