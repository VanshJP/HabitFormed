import AppIntents

/// "Tell Habit Formed": a whole sentence, read the same way as in the app.
struct TellIntent: AppIntent {
    static let title: LocalizedStringResource = "Say what you did"
    static let description = IntentDescription("Logs everything in a sentence.")
    /// Goals asked for here wait under this key for the app, to be started.
    static let wishKey = "voice.wish"

    @Parameter(title: "What you did", requestValueDialog: "What did you do?") var said: String

    static var parameterSummary: some ParameterSummary { Summary("Log \(\.$said)") }

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
        let outcome = await Voice.hear(said)
        await AfterWrite.finish()
        // Read by the app's sheet, which adds them.
        if let wishes = outcome.wishes { UserDefaults.standard.set(wishes.saved, forKey: Self.wishKey) }
        return .result(dialog: "\(answer(outcome))", snippetIntent: LoggedSnippet(receipt: outcome.receipt?.id))
    }

    @MainActor private func answer(_ outcome: Voice.Outcome) -> String {
        if outcome.askedToUndo { return outcome.takenBack == nil ? "Nothing to undo" : "Taken back" }
        if outcome.isQuiet { return "Okay" }
        var said: [String] = []
        if let changes = outcome.receipt?.changes {
            said.append(changes.count == 1 ? changes[0].left : changes.map(\.line).joined(separator: ". "))
        }
        if !outcome.already.isEmpty { said.append("\(outcome.already.formatted(.list(type: .and))) already logged") }
        if let noNumber = outcome.noNumber { said.append(noNumber) }
        let unsure = names(outcome.guesses)
        if !unsure.isEmpty { said.append("Not logged, not sure: \(unsure)") }
        if let wishes = outcome.wishes { said.append("Open Habit Formed to add \(wishes.goals.count == 1 ? "it" : "them")") }
        return said.isEmpty ? "Nothing to log" : said.joined(separator: ". ")
    }

    @MainActor private func names(_ guesses: [Heard.Entry]) -> String {
        var names: [String] = []
        for name in guesses.compactMap({ Voice.climb($0.goalID)?.name }) where !names.contains(name) { names.append(name) }
        return names.formatted(.list(type: .and))
    }
}
