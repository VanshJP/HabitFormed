import Foundation

/// How long someone may be quiet before their sentence is over. It goes by the
/// words: "I want to" is never the end of one.
nonisolated enum Pause {
    /// Nothing more is coming.
    static let finished = 1.2
    /// What you want takes more thinking than what you did.
    static let wishing = 2.2
    static let trailing = 3.5

    static func seconds(after words: String, isGoal: Bool) -> Double {
        if isTrailing(words) { return trailing }
        return isGoal || HeardParser.isWish(words) ? wishing : finished
    }

    private static let open = Pattern(#"\b(to|and|or|but|a|an|the|my|for|by|in|on|at|of|with|from|until|before|after|every|per|about|around|like|um+|uh+|so|then|because|plus|also|is|im|ill|i|want|wanna|gonna|weigh|weighed)$"#)

    /// It stops in the middle of saying something.
    static func isTrailing(_ words: String) -> Bool { open.matches(Words.plain(words)) }
}
