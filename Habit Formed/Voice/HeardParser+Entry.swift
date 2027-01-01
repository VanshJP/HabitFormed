import Foundation

nonisolated extension HeardParser {
    enum Placed {
        case found([Heard.Entry])
        /// Understood, and there is nothing to write.
        case nothing
        /// It rose or fell, and nobody has said from where.
        case unsaid(UUID)
        case lost
    }

    private static let filler: Set<String> = Set(("i im ive am at now it its is was today this morning up to still just about around the a "
        + "said says me of so far yesterday evening tonight my number").split(separator: " ").map { Words.stem(String($0)) })
    private static let chatter: Set<String> = Set(("great good nice bad fun tired happy feel felt was it that day lunch breakfast work "
        + "thing stuff okay ok yeah well hey so um uh pretty very really").split(separator: " ").map { Words.stem(String($0)) })

    func place(_ clause: Clause, on day: Date, pending: inout UUID?) -> Placed {
        if clause.words.isEmpty { return .nothing }
        // A number and nothing else.
        let others = clause.words.filter { $0.value == nil && !Self.filler.contains($0.stem) && !["lb", "kg", "percent"].contains($0.stem) }
        let numbers = clause.words.compactMap(\.value)
        if others.isEmpty, numbers.count == 1, !clause.isNegated {
            guard let goal = owner(of: numbers[0], clause, pending: pending) else { return .lost }
            pending = goal.climb.id
            return .found([reading(numbers[0], goal, clause, day)])
        }
        let isWithout = clause.isNegated || clause.words.contains { ["free", "sober", "clean"].contains($0.text) }
        if clause.isNegated {
            guard let goal = matcher.pick(matcher.best(clause, without: true), on: day) else { return .nothing }
            return step(goal, clause, day)
        }
        var found = matcher.best(clause)
        // "had a beer" moves nothing on the way to giving it up.
        if !isWithout, !Lexicon.tags(of: clause.words).isDisjoint(with: Lexicon.vices),
           matcher.profiles.contains(where: { !$0.vices.isDisjoint(with: Lexicon.tags(of: clause.words)) }), found.isEmpty { return .nothing }
        if found.isEmpty {
            let content = Set(clause.stems).subtracting(Lexicon.stops).subtracting(Self.chatter).subtracting(["#"])
            return content.isEmpty ? .nothing : .lost
        }
        // Among equals, the one whose number this could be.
        if let number = numbers.first, found.count > 1 {
            let fitting = found.filter { $0.couldBe(number) }
            if !fitting.isEmpty { found = fitting }
        }
        guard let goal = matcher.pick(found, on: day) else { return .lost }
        pending = goal.climb.id
        return entry(goal, clause, day)
    }

    /// Whose a number said by itself is: the goal just spoken of, else the one
    /// on screen, else the only one it could be.
    private func owner(of value: Double, _ clause: Clause, pending: UUID?) -> Profile? {
        if let pending, let goal = matcher.profile(pending), goal.couldBe(value) { return goal }
        if let focus = matcher.focus { return matcher.profile(focus).flatMap { $0.climb.number == nil || value <= 0 ? nil : $0 } }
        var fits = matcher.profiles.filter { $0.couldBe(value) }
        if clause.words.contains(where: { $0.stem == "percent" }) { fits = fits.filter { $0.climb.number?.unit == "%" } }
        return fits.count == 1 ? fits[0] : nil
    }

    /// What a clause did for a goal already chosen.
    func entry(_ goal: Profile, _ clause: Clause, _ day: Date) -> Placed {
        switch goal.counts {
        case nil: step(goal, clause, day)
        case .measure?: measured(goal, clause, day)
        case .money?: money(goal, clause, day)
        case .tally?: tally(goal, clause, day)
        case .audience?: audience(goal, clause, day)
        }
    }

    func step(_ goal: Profile, _ clause: Clause, _ day: Date, amount: Double? = nil) -> Placed {
        // With no step to its name, "saved $200" moves the number itself.
        if goal.climb.legs.isEmpty { return amount.map { changed(goal, $0, clause, day) } ?? .lost }
        let amounts = Amounts(clause, unit: goal.climb.number?.unit ?? "")
        guard let leg = Legs.choose(goal.climb, clause, pacedOnly: goal.counts == .measure) else { return .lost }
        let count = min(max(amounts.times ?? (amount == nil ? Self.many(of: leg, amounts) : nil) ?? 1, 1), 10)
        return .found([.init(goalID: goal.climb.id, what: .step(legID: leg.id, count: count, amount: amount), words: clause.said, day: day)])
    }

    /// "Two TikToks" is "Create a TikTok" twice, but "10 words" is one "Learn
    /// 10 words".
    private static func many(of leg: Climb.Leg, _ amounts: Amounts) -> Int? {
        let words = Words.of(leg.title)
        guard !words.contains(where: { $0.value != nil }) else { return nil }
        let named = Set(words.map(\.stem)).subtracting(Lexicon.stops)
        return amounts.values.first { !$0.isMoney && $0.value >= 1 && $0.value <= 10 && named.contains(Words.stem($0.unit)) }.map { Int($0.value) }
    }

    func changed(_ goal: Profile, _ delta: Double, _ clause: Clause, _ day: Date) -> Placed {
        // What is counted up from nothing can begin with what was added to it.
        if goal.climb.isUnsaid, delta < 0 || goal.climb.number?.start != 0 { return .unsaid(goal.climb.id) }
        return .found([reading(max(0, goal.climb.numberNow + delta), goal, clause, day, change: delta)])
    }

    func reading(_ value: Double, _ goal: Profile, _ clause: Clause, _ day: Date, change: Double? = nil) -> Heard.Entry {
        .init(goalID: goal.climb.id, what: .reading(value), words: clause.said, day: day, change: change)
    }
}
