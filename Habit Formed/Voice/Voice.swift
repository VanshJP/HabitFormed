import Foundation

/// The one way in for a sentence, from the app or from Siri.
enum Voice {
    struct Outcome: Sendable {
        /// What was written. Undo with `Logbook.undo(receipt.id)`.
        var receipt: Receipt?
        /// What "undo" or "take back the run" took back.
        var takenBack: Receipt?
        /// A new goal asked for, to be planned.
        var wish: String?
        var unplaced: [String] = []
        /// Not written: the screen offers each, and a tap hands it to `Logbook.apply`.
        var guesses: [Heard.Entry] = []
        /// "Undo" was said. With `takenBack` nil there was nothing to take.
        var askedToUndo = false

        /// Nothing done and nothing wrong, as with "I didn't run": say nothing.
        var isQuiet: Bool { receipt == nil && takenBack == nil && wish == nil && unplaced.isEmpty && guesses.isEmpty && !askedToUndo }
    }

    /// `focus` is the goal on screen, which a number said by itself belongs to.
    static func hear(_ said: String, focus: UUID? = nil, mode: HeardParser.Mode = .log) async -> Outcome {
        let climbs = Store.goals().map(\.climb)
        let parser = HeardParser(climbs, focus: focus, lastNumber: Receipts.lastNumber, mode: mode)
        let rules = parser.read(said)
        if let back = rules.takeBack { return Outcome(takenBack: Logbook.takeBack(back.goalID), askedToUndo: true) }
        if mode == .newGoal { return Outcome(wish: rules.wish) }
        let model = parser.isPointing(said) ? nil
            : await HeardModel.read(said, parts: parser.parts(of: said).map(\.clause.said), among: climbs)
        let heard = Agreement.of(rules, model, parser, said)
        // Words the model placed are asked about, so they are not also lost.
        let unplaced = heard.unplaced.filter { words in !heard.guesses.contains { words.contains($0.words) } }
        return Outcome(receipt: Logbook.apply(heard.entries), wish: heard.wish, unplaced: unplaced, guesses: heard.guesses)
    }

    /// Words the recognizer should lean toward.
    static func vocabulary(_ climbs: [Climb]) -> [String] {
        Array(climbs.flatMap { [$0.title, $0.name] + $0.legs.map(\.title) }.prefix(100))
    }
}
