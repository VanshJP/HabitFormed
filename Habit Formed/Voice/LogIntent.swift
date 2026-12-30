import AppIntents
import os

/// "Log a book". Runs in the app's process without opening it, where there is
/// one writer.
struct LogIntent: AppIntent {
    static let title: LocalizedStringResource = "Log"
    static let description = IntentDescription("Records a step, or a number, for a goal.")

    @Parameter(title: "Goal", requestValueDialog: "Which goal?") var goal: GoalEntity
    @Parameter(title: "Amount") var amount: Double?

    static var parameterSummary: some ParameterSummary { Summary("Log \(\.$goal)") { \.$amount } }

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
        Logger(subsystem: "com.vansh.Habit-Formed", category: "voice")
            .notice("Log, in \(ProcessInfo.processInfo.processName, privacy: .public)")
        guard let climb = Store.goal(goal.id)?.climb, climb.currentLeg != nil else { throw Trouble.gone }
        let entry: Heard.Entry
        switch LogRule.entry(climb, amount: amount) {
        case .entry(let found): entry = found
        case .ask(let question): throw $amount.needsValueError(IntentDialog(stringLiteral: question))
        }
        guard let receipt = Logbook.apply([entry]), let change = receipt.changes.first else { throw Trouble.gone }
        await AfterWrite.finish()
        return .result(dialog: "\(change.left)", snippetIntent: LoggedSnippet(receipt: receipt.id))
    }

    nonisolated enum Trouble: Error, CustomLocalizedStringResourceConvertible {
        case gone
        var localizedStringResource: LocalizedStringResource { "That goal has nothing left to log" }
    }
}
