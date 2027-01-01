import Foundation

/// Sets the two readings side by side. What both say is written; what only one
/// says waits for a yes.
nonisolated enum Agreement {
    static func of(_ rules: Heard, _ model: [ModelItem]?, _ parser: HeardParser, _ said: String) -> Heard {
        var heard = both(rules, model, parser, said)
        if parser.isAdrift(said) {
            for i in heard.entries.indices { heard.entries[i].isAdrift = true }
            for i in heard.guesses.indices { heard.guesses[i].isAdrift = true }
        }
        let unsure = heard.entries.filter { $0.isAdrift || isUnsure($0, parser) }
        heard.entries.removeAll(where: unsure.contains)
        heard.guesses = unsure + heard.guesses
        return heard
    }

    private static func both(_ rules: Heard, _ model: [ModelItem]?, _ parser: HeardParser, _ said: String) -> Heard {
        var heard = rules
        heard.entries = []
        // A wish or a take back is the rules' to call: neither reader adds one.
        guard rules.takeBack == nil else { return heard }
        if parser.isPointing(said) {
            heard.entries = rules.entries
            return heard
        }
        let parts = parser.parts(of: said)
        guard let model else {
            // No second reader: a sentence with a turn in it is asked about.
            let isPlain = rules.unplaced.isEmpty && parts.count == Clause.split(said).joined().count
                && !parts.contains { $0.clause.isNegated || $0.clause.isIntended || $0.clause.isSomeoneElses }
            if isPlain { heard.entries = rules.entries } else { heard.guesses = rules.entries }
            return heard
        }
        let named = rules.entries.filter { isNamed($0, model, parts, parser) }
        // What was said by its own name is not also something else.
        let seconded = parser.heard(model, of: parts).filter { found in
            !named.contains { $0.words == parts[found.part].clause.said && $0.goalID != found.entry.goalID }
        }
        for entry in rules.entries {
            if named.contains(entry) || isStanding(entry, in: model) || seconded.contains(where: { same($0.entry, entry) && !disputes($0, entry, parser) && !denied(entry, in: model) }) {
                heard.entries.append(entry)
            } else {
                heard.guesses.append(entry)
            }
        }
        for found in seconded {
            let entry = corrected(found, parser) ?? found.entry
            // One question for each step of a goal on a day.
            if let i = heard.guesses.firstIndex(where: { slot($0, entry) }) {
                if corrected(found, parser) != nil { heard.guesses[i] = entry }
            } else if !heard.entries.contains(where: { slot($0, entry) }) {
                heard.guesses.append(entry)
            }
        }
        return heard
    }

    /// A number from another time, or one only hoped for.
    private static let notNow = Pattern(#"\b(used to|target|goal|ideal|aim(ing)?|hop(e|ing)|started|began|back (in|when)|(months?|years?) ago|last year|old|other|in (january|february|march|april|may|june|july|august|september|october|november|december))\b"#)

    /// A number or a day was said that the entry does not hold.
    private static func isUnsure(_ entry: Heard.Entry, _ parser: HeardParser) -> Bool {
        let clause = Clause(entry.words)
        if HeardDay.isUnsure(clause.whole) || parser.matcher.calendar.days(from: entry.day, to: parser.today) > 60 { return true }
        if entry.isReading, notNow.matches(clause.whole) { return true }
        // "20 more users" are on top of however many there were, and nobody said.
        if entry.change != nil, let goal = parser.matcher.profile(entry.goalID), goal.climb.isUnsaid, goal.counts == .audience { return true }
        guard case .step(_, let count, nil) = entry.what, let goal = parser.matcher.profile(entry.goalID), goal.counts != nil else { return false }
        let unit = goal.climb.number?.unit ?? ""
        return count == 1 && Amounts(clause, unit: unit).value(for: unit).map { $0 != 1 } ?? false
    }

    private static func slot(_ a: Heard.Entry, _ b: Heard.Entry) -> Bool {
        guard a.goalID == b.goalID, a.day == b.day else { return false }
        return switch (a.what, b.what) {
        case (.step(let x, _, _), .step(let y, _, _)): x == y
        case (.reading, .reading): true
        default: false
        }
    }

    private static func same(_ a: Heard.Entry, _ b: Heard.Entry) -> Bool {
        a.goalID == b.goalID && a.day == b.day && a.what == b.what && a.change == b.change
    }

    /// "I weigh 179" is not a thing done, so whether it happened means nothing:
    /// it is enough that the model put it with the same goal.
    private static func isStanding(_ entry: Heard.Entry, in model: [ModelItem]) -> Bool {
        guard entry.isReading, entry.change == nil, !Clause(entry.words).namesSomeone else { return false }
        let of = model.filter { $0.goalID == entry.goalID }
        return !of.isEmpty && !of.contains { [.other, .planned].contains($0.happened) }
    }

    /// "Finished a book" is that step in its own words, so which goal it is for is
    /// not in doubt, and the model need only say that it was done.
    private static func isNamed(_ entry: Heard.Entry, _ model: [ModelItem], _ parts: [(clause: Clause, day: Date)], _ parser: HeardParser) -> Bool {
        guard case .step(let leg, 1, _) = entry.what, let i = parts.firstIndex(where: { $0.clause.said == entry.words }),
              model.contains(where: { $0.part == i && $0.happened == .did }), let climb = parser.matcher.profile(entry.goalID)?.climb,
              let step = climb.legs.first(where: { $0.id == leg }) else { return false }
        func content(_ text: String) -> Set<String> { Set(Words.of(text).map(\.stem)).subtracting(Lexicon.stops) }
        let name = content(step.title)
        return name.count > 1 && name == content(entry.words)
    }

    /// The model heard this goal spoken of and not done, and nowhere done.
    private static func denied(_ entry: Heard.Entry, in model: [ModelItem]) -> Bool {
        let of = model.filter { $0.goalID == entry.goalID }
        return !of.isEmpty && !of.contains { $0.happened == .did }
    }

    /// The model took the number for something else than the sums did.
    private static func disputes(_ found: HeardParser.ModelEntry, _ entry: Heard.Entry, _ parser: HeardParser) -> Bool {
        corrected(found, parser).map { !same($0, entry) } ?? false
    }

    /// The entry as the model's own word for the number would have it: a total
    /// where the sums added, or money taken out where they put it in.
    private static func corrected(_ found: HeardParser.ModelEntry, _ parser: HeardParser) -> Heard.Entry? {
        var entry = found.entry
        if entry.isReading, let change = entry.change, let goal = parser.matcher.profile(entry.goalID), [.money, .tally].contains(goal.counts) {
            switch found.kind {
            case .total?: (entry.what, entry.change) = (.reading(abs(change)), nil)
            case .taken? where change > 0 && goal.counts == .money: (entry.what, entry.change) = (.reading(max(0, goal.climb.numberNow - change)), -change)
            default: return nil
            }
            return entry
        }
        guard case .step(let leg, let count, let amount?) = entry.what,
              let counts = parser.matcher.profile(entry.goalID)?.counts else { return nil }
        switch found.kind {
        case .total?: entry.what = .reading(abs(amount))
        case .taken? where amount > 0 && counts == .money: entry.what = .step(legID: leg, count: count, amount: -amount)
        default: return nil
        }
        return entry
    }
}
