import Foundation

/// The one way in for a sentence, from the app or from Siri.
enum Voice {
    struct Outcome: Sendable {
        /// What was written. Undo with `Logbook.undo(receipt.id)`.
        var receipt: Receipt?
        /// What "undo" or "take back the run" took back.
        var takenBack: Receipt?
        /// New goals asked for, for the screen that makes them.
        var wishes: Wishes?
        var unplaced: [String] = []
        /// Not written: the screen offers each, and a tap hands it to `Logbook.apply`.
        var guesses: [Heard.Entry] = []
        /// "Undo" was said. With `takenBack` nil there was nothing to take.
        var askedToUndo = false

        /// Nothing done and nothing wrong, as with "I didn't run": say nothing.
        var isQuiet: Bool { receipt == nil && takenBack == nil && wishes == nil && unplaced.isEmpty && guesses.isEmpty && !askedToUndo }
    }

    /// `focus` is the goal on screen, which a number said by itself belongs to.
    static func hear(_ said: String, focus: UUID? = nil, mode: HeardParser.Mode = .log) async -> Outcome {
        let climbs = Store.goals().map(\.climb)
        let parser = HeardParser(climbs, focus: focus, lastNumber: Receipts.lastNumber, mode: mode)
        let rules = parser.read(said)
        if let back = rules.takeBack { return Outcome(takenBack: Logbook.takeBack(back.goalID), askedToUndo: true) }
        if mode == .newGoal { return Outcome(wishes: await wishes(in: rules.wish, isSure: true)) }
        // All of it a wish, it has nothing for the first reader.
        let isOnlyWish = rules.wish != nil && rules.entries.isEmpty && rules.unplaced.isEmpty
        let model = parser.isPointing(said) || isOnlyWish ? nil
            : await HeardModel.read(said, parts: parser.parts(of: said).map(\.clause.said), among: climbs)
        let heard = Agreement.of(rules, model, parser, said)
        // Words the model placed are asked about, so they are not also lost.
        let unplaced = heard.unplaced.filter { words in !heard.guesses.contains { words.contains($0.words) } }
        let isNothing = heard.entries.isEmpty && heard.guesses.isEmpty
        var outcome = Outcome(receipt: Logbook.apply(heard.entries), unplaced: unplaced, guesses: heard.guesses)
        if let wish = heard.wish {
            // The rules hear where a wish starts, and not always all of it.
            outcome.wishes = await wishes(in: isNothing ? said : wish, isSure: true)
        } else if isNothing, parser.mayBeWish(said) {
            outcome.wishes = await wishes(in: said, isSure: false)
            if outcome.wishes != nil { outcome.unplaced = [] }
        }
        return outcome
    }

    /// The goals in a sentence. The model parts them, and the rules do without
    /// it. Unless it is sure to be a wish, only the model can say that it is.
    private static func wishes(in said: String?, isSure: Bool) async -> Wishes? {
        guard let said else { return nil }
        let found = await WishModel.answer(to: said).flatMap { Wishes.read($0, of: said) }
        return found ?? (isSure ? Wishes.parted(said) : nil)
    }

    /// Words the recognizer should lean toward.
    static func vocabulary(_ climbs: [Climb]) -> [String] {
        Array(climbs.flatMap { [$0.title, $0.name] + $0.legs.map(\.title) }.prefix(100))
    }
}
