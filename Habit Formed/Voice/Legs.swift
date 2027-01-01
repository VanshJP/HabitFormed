import Foundation

/// Which leg of a matched goal a clause did.
nonisolated enum Legs {
    static func shared(_ leg: Climb.Leg, _ clause: Clause) -> Set<String> {
        var words = Words.of(leg.title)
        if words.first?.text == "book" { words[0].text = "reserve" }
        return Set(words.map(\.stem)).intersection(clause.stems).subtracting(Lexicon.stops).subtracting(["#"])
    }

    /// Said back word for word, whatever number is in it.
    static func isSaid(_ leg: Climb.Leg, _ clause: Clause) -> Bool {
        let own = shared(leg, Clause(leg.title))
        return own.count >= 3 && own.isSubset(of: shared(leg, clause))
    }

    private static func fits(_ leg: Climb.Leg, _ clause: Clause) -> Bool {
        let tags = Lexicon.tags(of: clause.words)
        return !shared(leg, clause).isEmpty || (leg.health.map { tags.contains(Lexicon.tag(of: $0)) } ?? false)
            || !Lexicon.tags(of: Words.of(leg.title)).isDisjoint(with: tags)
    }

    /// Two words for the same thing done: a soccer game is a match.
    private static let sameAs = ["climb": "hike", "game": "match"].reduce(into: [:]) { $0[Words.stem($1.key)] = Words.stem($1.value) }

    /// What is said, less the words that only say that it is over.
    private static func content(_ words: [Word]) -> Set<String> {
        Set(words.map { $0.value == nil ? sameAs[$0.stem] ?? $0.stem : $0.text }).subtracting(Lexicon.stops).subtracting(["finish", "complet"])
    }

    /// "Did a muscle up" is all of "Do a muscle up", and "practiced muscle ups" is not.
    private static func isAll(_ leg: Climb.Leg, _ clause: Clause) -> Bool {
        let words = Words.of(leg.title), own = content(words)
        // Three of them are one of them, and ten of twenty are not.
        let said = content(words.contains { $0.value != nil } ? clause.words : clause.words.filter { $0.value == nil })
        return own.count > 1 ? own.isSubset(of: said) : !own.isEmpty && own == said
    }

    /// A one-off is only checked when its own words are said, and the thing
    /// itself only when nearly all of it is.
    private static func names(_ leg: Climb.Leg, _ clause: Clause, in climb: Climb) -> Bool {
        if leg.id == climb.legs.last?.id, isAll(leg, clause) { return true }
        let shared = shared(leg, clause)
        if climb.isSummitLeg(leg) { return shared.count >= 2 }
        let title = Set(Words.of(climb.title).map(\.stem))
        return shared.count >= 2 || !shared.subtracting(title).isEmpty
    }

    static func choose(_ climb: Climb, _ clause: Clause, pacedOnly: Bool = false) -> Climb.Leg? {
        guard let current = climb.currentLeg else { return nil }
        let open = climb.legs.filter { !climb.isDone($0) }
        if !pacedOnly, let said = open.first(where: { isSaid($0, clause) }) { return said }
        if let once = open.first(where: { $0.isOnce && names($0, clause, in: climb) && (!pacedOnly || $0.id == current.id) }) { return once }
        let paced = open.filter { !$0.isOnce }
        if !current.isOnce, fits(current, clause) { return current }
        if let other = paced.first(where: { fits($0, clause) }) { return other }
        return current.isOnce ? paced.first : current
    }
}
