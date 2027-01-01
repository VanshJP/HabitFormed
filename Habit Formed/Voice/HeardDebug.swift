#if DEBUG
import Foundation
import FoundationModels
import os

/// `-say "finished a book"` runs a sentence, `-hear /path.aiff` a recording,
/// and the log says what came of it. "|" parts sentences. Writes to whatever store is open, so
/// launch with `-demo`.
enum HeardDebug {
    private static let log = Logger(subsystem: "com.vansh.Habit-Formed", category: "voice")

    private static func run(_ said: String) async {
        log.notice("Model: \(String(describing: SystemLanguageModel.default.availability), privacy: .public)")
        let outcome = await Voice.hear(said)
        let lines = (outcome.receipt ?? outcome.takenBack)?.changes.map { "\($0.line) (\($0.left))" } ?? []
        log.notice("Said: \(said, privacy: .public)")
        log.notice("\(outcome.takenBack == nil ? "Logged" : "Taken back", privacy: .public): \(lines.joined(separator: "; "), privacy: .public)")
        log.notice("Asked: \(outcome.guesses.map { "\(Voice.climb($0.goalID)?.title ?? "") (\($0.yes(Voice.climb($0.goalID))))" }.joined(separator: "; "), privacy: .public)")
        log.notice("Wish: \(outcome.wishes?.goals.joined(separator: " | ") ?? "-", privacy: .public) Already: \(outcome.already.joined(separator: ", "), privacy: .public) Unplaced: \(outcome.unplaced.joined(separator: "; "), privacy: .public)\(outcome.noNumber.map { " " + $0 } ?? "", privacy: .public)")
    }

    static func run() {
        let defaults = UserDefaults.standard
        let typed = defaults.string(forKey: "say")
        let file = defaults.string(forKey: "hear")
        guard typed != nil || file != nil else { return }
        Task {
            var said = typed
            if let file {
                let ear = Ear()
                said = await ear.listen(file: URL(filePath: file), vocabulary: Voice.vocabulary(Voice.climbs()))
                log.notice("Heard: \(said ?? "nothing, \(ear.state)", privacy: .public)")
            }
            guard let said, !said.isEmpty else { return }
            // "|" parts one sentence from the next.
            for sentence in said.split(separator: "|") { await run(String(sentence)) }
        }
    }
}
#endif
