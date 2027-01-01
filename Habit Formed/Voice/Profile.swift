import Foundation

/// The words a goal answers to, each weighed by where it came from.
nonisolated struct Profile: Sendable {
    enum Counts: Sendable { case money, tally, audience, measure }

    var climb: Climb
    var stems: [String: Double] = [:]
    var tags: [String: Double] = [:]
    /// What is given up, for a goal about going without.
    var vices: Set<String> = []

    private static let abstains = Pattern(#"^(quit|stop|no |less |cut |give up|avoid|drink less|be )|\b(without|sober|free)\b|\b(quit|cut out|off)\b"#)

    init(_ climb: Climb) {
        self.climb = climb
        let title = Words.of("\(climb.title) \(climb.name)")
        add(title, stem: 6, tag: 5)
        if let number = climb.number, !number.unit.isEmpty {
            let unit = Words.of(number.isMoney ? "save saving savings dollar" : number.unit)
            add(unit, stem: 6, tag: 5)
            if ["lb", "kg", "%"].contains(number.unit), !Lexicon.tags(of: title).contains("gym") { tags["weigh"] = 5 }
        }
        let current = climb.currentLeg?.id
        for leg in climb.legs {
            // "Book a guide" is not a book.
            var words = Words.of(leg.title)
            if words.first?.text == "book" { words[0].text = "reserve" }
            let isNow = leg.id == current
            add(words, stem: isNow ? 4 : 2, tag: isNow ? 4 : 2)
            if let health = leg.health { tags[Lexicon.tag(of: health)] = max(tags[Lexicon.tag(of: health)] ?? 0, isNow ? 4 : 2) }
        }
        if let rule = climb.workouts {
            // Above a goal that only has the sport in its name: "played pickleball" is
            // the habit, and "entered a pickleball tournament" the goal.
            let words = rule.spoken.flatMap(Words.of)
            add(words, stem: 7, tag: 6)
        }
        if Self.abstains.matches(climb.title.lowercased()) {
            vices = Set(title.map(\.stem)).subtracting(Lexicon.stops)
                .subtracting(["quit", "stop", "less", "cut", "drink", "free", "giv", "avoid", "without", "off", "be"])
                .union(Lexicon.tags(of: title).intersection(Lexicon.vices))
            if Lexicon.tags(of: title).contains("drink") { vices.insert("drink") }
        }
    }

    private mutating func add(_ words: [Word], stem: Double, tag: Double) {
        for word in words where word.value == nil && !Lexicon.stops.contains(word.stem) {
            stems[word.stem] = max(stems[word.stem] ?? 0, stem)
        }
        for found in Lexicon.tags(of: words) { tags[found] = max(tags[found] ?? 0, tag) }
    }

    var counts: Counts? {
        guard let number = climb.number else { return nil }
        if number.isMoney { return .money }
        if ["books", "words", "pages", "miles", "km", "posts", "videos", "songs", "episodes", "countries", "states", "parks",
            "mountains", "peaks", "races", "recipes", "drawings", "paintings", "places", "cities", "hours"].contains(number.unit) { return .tally }
        if ["users", "customers", "clients", "subscribers", "followers", "downloads", "signups", "members", "views",
            "visitors", "sales", "orders", "friends"].contains(number.unit) { return .audience }
        return .measure
    }

    /// Whether a number said by itself could be this goal's.
    func couldBe(_ value: Double) -> Bool {
        guard let number = climb.number, value > 0 else { return false }
        let now = climb.numberNow
        // Wide on purpose: two goals it might be means asking, not guessing.
        if counts == .measure {
            let marks = [now, number.start, number.target].filter { $0 > 0 }
            return value >= (marks.min() ?? 0) * 0.85 && value <= (marks.max() ?? 0) * 1.15
        }
        return value >= max(1, now * 0.8) && value <= max(number.target, now) * 1.2
    }
}
