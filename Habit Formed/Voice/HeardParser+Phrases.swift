import Foundation

/// Sentences that point at something instead of naming it: "undo the book",
/// "done", "same as yesterday", "another fifty".
nonisolated extension HeardParser {
    private static let opening = Pattern(#"^(?:(?:oh|no|wait|actually|sorry|please|um) )*(undo|take (?:that|it) (?:back|off)|take back|scratch(?: that)?|never ?mind|remove|delete|cancel)\b"#)
    private static let anywhere = Pattern(#"\b(undo|take (?:that|it) (?:back|off)|take back|scratch that)\b"#)
    private static let didIt = Pattern(#"^(?:(?:ok|okay|yes|yeah|well) )?(?:i )?(?:(?:did|have) )?(?:(?:did|do) (?:it|that)|done|finished it|got it done)(?: today| this morning| tonight| though)*$"#)
    private static let unchanged = Pattern(#"\b(same as (yesterday|before|last time)|no change|unchanged|still the same|same again)\b"#)

    /// "Undo the book, I didn't finish it" takes back, and never logs.
    func takingBack(_ typed: String) -> Heard? {
        let parts = Clause.split(typed).joined().map { Words.plain($0) }
        guard let found = parts.firstIndex(where: { Self.opening.matches($0) }) ?? parts.firstIndex(where: { Self.anywhere.matches($0) }),
              let match = Self.opening.first(in: parts[found]) ?? Self.anywhere.first(in: parts[found]) else { return nil }
        let rest = Clause(String(parts[found][match.range.upperBound...]))
        let named = !Set(rest.stems).subtracting(Lexicon.stops).subtracting(["#", "last", "log", "entry", "on"]).isEmpty
        var goal = matcher.pick(matcher.best(rest), on: today)
        if named, goal == nil { return Heard(unplaced: [typed]) }
        // "I didn't actually run, undo that."
        if goal == nil { goal = matcher.best(Clause(String(parts[found][..<match.range.lowerBound]))).first }
        if goal == nil { goal = parts.indices.filter { $0 != found }.lazy.compactMap { matcher.best(Clause(parts[$0])).first }.first }
        return Heard(takeBack: .init(goalID: goal?.climb.id, words: typed))
    }

    /// "Done" is the goal on screen; "no change" writes a number down again.
    /// Nil when the clause is neither, empty when it points at nothing.
    func asBefore(_ clause: Clause, on day: Date, mentioned: UUID?) -> [Heard.Entry]? {
        let said = clause.words.map(\.text).joined(separator: " ")
        let isSame = Self.unchanged.matches(said)
        guard isSame || Self.didIt.matches(said) else { return nil }
        // "Same as yesterday" is said today.
        let now = isSame ? today : day
        let named = isSame ? matcher.best(Clause(Self.unchanged.replacing(in: said, with: ""))).first : nil
        var goal = named ?? [mentioned, matcher.focus].compactMap { $0 }.lazy.compactMap { matcher.profile($0) }.first
        if goal == nil, isSame {
            let measured = matcher.profiles.filter { $0.counts == .measure }
            goal = measured.count == 1 ? measured[0] : nil
        }
        // "Done" with nothing to mean is worth saying so.
        guard let goal else { return [] }
        if isSame, goal.climb.number != nil { return [reading(goal.climb.numberNow, goal, clause, now)] }
        guard case .found(let found) = step(goal, Clause(""), now) else { return nil }
        return found.map { var entry = $0; entry.words = clause.said; return entry }
    }

    /// "And again this morning", "and another fifty today".
    func repeated(_ clause: Clause, on day: Date, after last: Heard.Entry?) -> Heard.Entry? {
        guard var entry = last, case .step(let leg, _, let amount) = entry.what,
              clause.words.contains(where: { ["again", "another", "more"].contains($0.text) }),
              Set(clause.stems).subtracting(Lexicon.stops).subtracting(["#", "dollar", "again", "anoth", "mor"]).isEmpty else { return nil }
        let number = clause.words.compactMap(\.value).first
        entry.what = .step(legID: leg, count: 1, amount: amount.map { old in number.map { old < 0 ? -$0 : $0 } ?? old })
        entry.day = day
        entry.words = clause.said
        return entry
    }

    /// Nothing in it was done, and it may still ask for something: "start
    /// meditating every day". What is only for today is not a goal.
    func mayBeWish(_ text: String) -> Bool {
        let clauses = Clause.split(text).joined().map(Clause.init)
        return !isPointing(text) && !Self.soon.matches(Words.plain(text))
            && clauses.contains { !$0.isNegated && !$0.isSomeoneElses }
    }

    private static let pointers = Set("no sorry actually wait oops i im meant mean make that it its was at lb kg percent pounds"
        .split(separator: " ").map(String.init))

    /// "178", "done", "no, 185": all of it leans on the goal on screen or the
    /// last number, which the model is not told of.
    func isPointing(_ text: String) -> Bool {
        let clauses = Clause.split(text).joined().map(Clause.init)
        return !clauses.isEmpty && clauses.allSatisfy { clause in
            let said = clause.words.map(\.text).joined(separator: " ")
            return Self.didIt.matches(said) || Self.unchanged.matches(said)
                || clause.words.allSatisfy { $0.value != nil || Self.pointers.contains($0.text) }
        }
    }
}
