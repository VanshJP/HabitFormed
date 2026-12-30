import AppIntents

/// "Tell Habit Formed": a whole sentence, read the same way as in the app.
struct TellIntent: AppIntent {
    static let title: LocalizedStringResource = "Say what you did"
    static let description = IntentDescription("Logs everything in a sentence.")
    /// A wish heard here waits under this key for the app to plan it.
    static let wishKey = "voice.wish"

    @Parameter(title: "What you did", requestValueDialog: "What did you do?") var said: String

    static var parameterSummary: some ParameterSummary { Summary("Log \(\.$said)") }

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
        let outcome = await Voice.hear(said)
        await AfterWrite.finish()
        if let wish = outcome.wish { UserDefaults.standard.set(wish, forKey: Self.wishKey) }
        return .result(dialog: "\(answer(outcome))", snippetIntent: LoggedSnippet(receipt: outcome.receipt?.id))
    }

    @MainActor private func answer(_ outcome: Voice.Outcome) -> String {
        if outcome.askedToUndo { return outcome.takenBack == nil ? "Nothing to undo" : "Taken back" }
        if outcome.isQuiet { return "Okay" }
        var said: [String] = []
        if let changes = outcome.receipt?.changes {
            said.append(changes.count == 1 ? changes[0].left : changes.map(\.line).joined(separator: ". "))
        }
        let unsure = names(outcome.guesses)
        if !unsure.isEmpty { said.append("Not logged, not sure: \(unsure)") }
        if outcome.wish != nil { said.append("Open Habit Formed to plan the new goal") }
        return said.isEmpty ? "Nothing to log" : said.joined(separator: ". ")
    }

    @MainActor private func names(_ guesses: [Heard.Entry]) -> String {
        var names: [String] = []
        for name in guesses.compactMap({ Store.goal($0.goalID)?.climb.name }) where !names.contains(name) { names.append(name) }
        return names.formatted(.list(type: .and))
    }
}
