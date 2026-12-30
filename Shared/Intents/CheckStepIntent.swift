import AppIntents
import os

/// A key on the widget, pressed. It runs in the app's process, where there is
/// one writer and the reminder can be rebuilt.
@available(iOS 27, *)
struct PressStepIntent: AppIntent {
    static let title: LocalizedStringResource = "Check off a step"
    static let isDiscoverable = false
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Goal") var goalID: String
    @Parameter(title: "Step") var legID: String
    @Parameter(title: "Done") var done: Bool

    init() {}

    init(goal: UUID, leg: UUID, done: Bool) {
        goalID = goal.uuidString
        legID = leg.uuidString
        self.done = done
    }

    @MainActor func perform() async throws -> some IntentResult {
        await CheckStepIntent(goal: goalID, leg: legID, done: done).check()
        return .result()
    }
}

/// The same before iOS 27, where only a `LiveActivityIntent` runs in the app. In
/// the simulator the system then waited three seconds for a Live Activity, and
/// took no other key until it had.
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

    init(goal: UUID, leg: UUID, done: Bool) { self.init(goal: goal.uuidString, leg: leg.uuidString, done: done) }

    init(goal: String, leg: String, done: Bool) {
        goalID = goal
        legID = leg
        self.done = done
    }

    @MainActor func perform() async throws -> some IntentResult {
        await check()
        return .result()
    }

    @MainActor func check() async {
        Logger(subsystem: "com.vansh.Habit-Formed", category: "widget")
            .notice("Check from the widget, in \(ProcessInfo.processInfo.processName, privacy: .public)")
        guard let goalID = UUID(uuidString: goalID), let legID = UUID(uuidString: legID),
              let goal = Store.goal(goalID) else { return }
        let isDone = (goal.steps ?? []).contains { $0.legID == legID && $0.dayKey == DayKey.key(.now) }
        if done != isDone { Self.write(goalID, legID, done) }
        await AfterWrite.finish()
    }
}
