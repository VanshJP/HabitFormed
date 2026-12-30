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

    /// A one-off is only checked when its own words are said, and the thing
    /// itself only when nearly all of it is.
    private static func names(_ leg: Climb.Leg, _ clause: Clause, in climb: Climb) -> Bool {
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
