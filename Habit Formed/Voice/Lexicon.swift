import Foundation

/// Everyday words for the same few activities.
nonisolated enum Lexicon {
    private static let lists: [String: String] = [
        "run": "run jog jogged sprint 5k 10k marathon", "read": "read book chapter page novel kindle",
        "weigh": "weigh scale", "save": "save saving deposit transfer invest dollar",
        "gym": "gym lift workout train training bench squat deadlift pushup pullup strength crossfit",
        "hike": "hike trail", "walk": "walk stroll steps", "swim": "swim pool lap", "ride": "bike ride cycle cycling peloton spin",
        "yoga": "yoga stretch pilates", "meditate": "meditate meditation breathe breathing mindful mindfulness headspace",
        "journal": "journal journaling diary", "write": "write draft essay",
        "language": "spanish french german italian japanese korean mandarin chinese portuguese hindi gujarati arabic duolingo vocab vocabulary",
        "music": "guitar piano violin drums ukulele chords", "call": "call ring facetime",
        "cook": "cook dinner recipe meal bake", "code": "code coding program programming leetcode commit",
        "post": "post publish video youtube tiktok upload episode",
        "users": "user signup customer client subscriber follower download",
        "sleep": "sleep bed bedtime", "water": "water hydrate", "sugar": "sugar sweets dessert candy soda",
        "drink": "alcohol beer wine booze sober", "smoke": "smoke smoking cigarette vape vaping nicotine",
        "phone": "phone scroll scrolling instagram reddit social screen", "caffeine": "caffeine coffee",
        "draw": "draw sketch paint painting", "tidy": "declutter clean tidy donate",
    ]

    private static let byStem: [String: Set<String>] = lists.reduce(into: [:]) { found, list in
        for word in list.value.split(separator: " ") { found[Words.stem(String(word)), default: []].insert(list.key) }
    }

    static let vices: Set<String> = ["sugar", "drink", "smoke", "phone", "caffeine"]

    /// Words of someone who saw it done, or only got ready.
    static let onlooking: Set<String> = ["watch", "watched", "watching", "saw", "seen", "tv", "ticket", "tickets", "buy", "bought", "buying", "ordered", "shoes", "signed", "booked"]

    /// Words that carry nothing about which goal is meant.
    static let stops: Set<String> = Set("""
        a an the to of my your our their for and or in on at i im ive is it its was were am be been with get got do did go went
        new more another one every each day week month year time minute min hour first pick some about then this that these today
        yesterday morning afternoon evening night tonight just me myself thing also finally again really actually so up out
        are where who what when how can will would could should them they he she we us you his her from by as if than too very all any ups home monday tuesday wednesday thursday friday saturday sunday last ago make take have had has not no half bit little lot
        """.split(whereSeparator: \.isWhitespace).map { Words.stem(String($0)) })

    static func tags(_ stem: String) -> Set<String> { byStem[stem] ?? [] }

    static func tags(of words: [Word]) -> Set<String> {
        var tags = words.reduce(into: Set<String>()) { $0.formUnion(Self.tags($1.stem)) }
        if words.contains(where: \.isMoney) { tags.insert("save") }
        if words.contains(where: { ["drink", "drank", "drinking"].contains($0.text) }), !words.contains(where: { $0.stem == "water" }) {
            tags.insert("drink")
        }
        // "phoned Mom", not "my phone"; "weights", not "weight".
        if words.contains(where: { ["phoned", "phoning"].contains($0.text) }) { tags.insert("call") }
        if words.contains(where: { $0.text == "weights" }) { tags.insert("gym") }
        // "A long talk with my parents on the phone" is a call.
        let texts = Set(words.map(\.text))
        if words.contains(where: { $0.stem == "talk" }), !texts.isDisjoint(with: ["phone", "mom", "dad", "parents", "grandma", "grandpa"]) {
            tags.insert("call")
        }
        return tags
    }

    /// What Apple Health would see of it, if it can.
    static func health(in title: String) -> HealthKind? {
        let tags = tags(of: Words.of(title))
        return HealthKind.allCases.first { tags.contains(tag(of: $0)) }
    }

    static func tag(of health: HealthKind) -> String {
        switch health {
        case .run: "run"
        case .walk: "walk"
        case .hike: "hike"
        case .ride: "ride"
        case .swim: "swim"
        case .strength: "gym"
        case .yoga: "yoga"
        case .mindful: "meditate"
        }
    }
}
