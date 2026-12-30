import Foundation

/// Which goal a clause is about.
nonisolated struct Matcher: Sendable {
    var profiles: [Profile]
    var date: Date
    var calendar: Calendar
    /// The goal on screen, which wins a tie.
    var focus: UUID?

    init(_ climbs: [Climb], date: Date, focus: UUID?, calendar: Calendar) {
        self.focus = focus
        profiles = climbs.filter { !$0.isSummited }.map(Profile.init)
        self.date = date
        self.calendar = calendar
    }

    func profile(_ id: UUID) -> Profile? { profiles.first { $0.climb.id == id } }

    /// Every goal that fits best. Words of a goal's own count more than words
    /// many goals share.
    func best(_ clause: Clause, without: Bool = false) -> [Profile] {
        let stems = Set(clause.words.filter { $0.value == nil || $0.text.hasSuffix("k") }.map(\.stem)).subtracting(Lexicon.stops)
        let tags = Lexicon.tags(of: clause.words)
        func share(_ count: Int) -> Double { Double(max(count, 1)).squareRoot() }
        let pool = profiles.filter { without ? isKept($0, clause, stems.union(tags)) : $0.vices.isEmpty || isWithout(clause) || isItsStep($0, clause) }
        let scored = pool.map { profile in
            var score = 0.0
            for stem in stems {
                guard let weight = profile.stems[stem] else { continue }
                score += weight / share(profiles.count { $0.stems[stem] != nil })
            }
            for tag in tags {
                guard let weight = profile.tags[tag] else { continue }
                score += weight / share(profiles.count { $0.tags[tag] != nil })
            }
            // Lunch with Mom is not a call to Mom.
            if profile.stems["call"] != nil, !tags.contains("call") { score = 0 }
            return (profile, score)
        }
        let top = scored.map(\.1).max() ?? 0
        guard top >= 0.6 else { return [] }
        return scored.filter { $0.1 > top - 0.01 }.map(\.0)
    }

    /// "No sugar today", "didn't drink": going without is the thing done.
    private func isKept(_ profile: Profile, _ clause: Clause, _ words: Set<String>) -> Bool {
        !profile.vices.isDisjoint(with: words) && isWithout(clause)
    }

    private func isWithout(_ clause: Clause) -> Bool {
        clause.isNegated || clause.words.contains { ["free", "sober", "clean"].contains($0.text) }
    }

    /// "Left the phone outside the bedroom" is its leg, said back.
    private func isItsStep(_ profile: Profile, _ clause: Clause) -> Bool {
        profile.climb.legs.contains { Legs.shared($0, clause).count >= 2 }
    }

    /// Of goals that fit equally, the one the day asks for, then the one left
    /// longest. Nil when that does not settle it.
    func pick(_ found: [Profile], on day: Date) -> Profile? {
        if found.count <= 1 { return found.first }
        if let shown = found.first(where: { $0.climb.id == focus }) { return shown }
        let asked = Set(profiles.map(\.climb).asks(on: day, calendar: calendar).map(\.goalID))
        let inDay = found.filter { asked.contains($0.climb.id) }
        let pool = inDay.isEmpty ? found : inDay
        let idle = pool.map { ($0, $0.climb.idleDays(on: day, calendar: calendar)) }
        let longest = idle.map(\.1).max() ?? 0
        let left = idle.filter { $0.1 == longest }
        return left.count == 1 ? left[0].0 : nil
    }
}
