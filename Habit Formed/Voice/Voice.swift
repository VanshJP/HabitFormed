import Foundation

/// The one way in for a sentence, from the app or from Siri. It logs habits and
/// goals alike.
enum Voice {
    struct Outcome: Sendable {
        /// What was written. Undo with `Logbook.undo(receipt.id)`.
        var receipt: Receipt?
        /// What "undo" or "take back the run" took back.
        var takenBack: Receipt?
        /// New things asked for, for the sheet that adds them.
        var wishes: Wishes?
        var unplaced: [String] = []
        /// Not written: the screen offers each, and a tap hands it to `Logbook.apply`.
        var guesses: [Heard.Entry] = []
        /// Goals that rose or fell before anyone said where they stand.
        var unsaid: [String] = []
        /// Habits that had their log for that day.
        var already: [String] = []
        /// "Undo" was said. With `takenBack` nil there was nothing to take.
        var askedToUndo = false

        /// Nothing done and nothing wrong, as with "I didn't run": say nothing.
        var isQuiet: Bool {
            receipt == nil && takenBack == nil && wishes == nil && unplaced.isEmpty && unsaid.isEmpty && guesses.isEmpty && already.isEmpty && !askedToUndo
        }

        /// "Body fat has no number yet".
        var noNumber: String? {
            unsaid.isEmpty ? nil : "\(unsaid.formatted(.list(type: .and))) \(unsaid.count > 1 ? "have" : "has") no number yet"
        }
    }

    /// Everything that can be logged by saying so. What Apple Health keeps by
    /// itself is not.
    static func climbs() -> [Climb] {
        HabitStore.habits().filter { $0.isLoggedByHand && $0.isActive(on: .now) }.map(\.climb) + Store.goals().map(\.climb).filter { !$0.isReadByItself }
    }

    static func climb(_ id: UUID) -> Climb? { HabitStore.habit(id)?.climb ?? Store.goal(id)?.climb }

    static func hear(_ said: String, mode: HeardParser.Mode = .log) async -> Outcome {
        let climbs = climbs()
        let parser = HeardParser(climbs, lastNumber: Receipts.lastNumber, mode: mode)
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
        let already = (heard.entries + heard.guesses).filter(Logbook.isLogged)
        var outcome = Outcome(receipt: Logbook.apply(heard.entries), unplaced: unplaced, guesses: heard.guesses.filter { !Logbook.isLogged($0) })
        outcome.unsaid = Set(heard.unsaid).compactMap { climb($0)?.numberName }
        for name in already.compactMap({ climb($0.goalID)?.title }) where !outcome.already.contains(name) { outcome.already.append(name) }
        if let wish = heard.wish {
            // The rules hear where a wish starts, and not always all of it.
            outcome.wishes = await wishes(in: isNothing ? said : wish, isSure: true)
        } else if isNothing, parser.mayBeWish(said) {
            outcome.wishes = await wishes(in: said, isSure: false)
            if outcome.wishes != nil { outcome.unplaced = [] }
        }
        return outcome
    }

    /// The new things in a sentence. The model parts them, and the rules do
    /// without it. Unless it is sure to be a wish, only the model can say that it is.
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
