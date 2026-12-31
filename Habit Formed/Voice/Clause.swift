import Foundation

/// One activity's worth of a sentence, and whether it happened.
nonisolated struct Clause: Sendable {
    /// As it was said.
    var said: String
    var words: [Word]
    var daysAgo: Int?
    /// "didn't", "skipped", "no".
    var isNegated = false
    /// Meant, not done.
    var isIntended = false
    var plain: String
    /// With what an "instead of" cuts from `plain`, where the day may be.
    var whole: String

    private static let others = Pattern(#"^(my (sister|brother|wife|husband|friend|son|daughter|kids?|mom|mum|dad|cousin|boss|roommate|partner|neighbor|coworker)|he|she|they) (wants?|wanted|needs?|hopes?|has|have|is|are|was|were|\w+ed|ran|did|went|got|swam|rode|wrote|read|finished|posted|saved)\b"#)

    private static let someone = Pattern(#"\b(he|she|they|his|her|their|sister|brother|wife|husband|friend|son|daughter|kids?|mom|mum|dad|cousin|boss|roommate|partner|neighbor|coworker)\b"#)

    /// Somebody else is in it, so a number may be theirs.
    var namesSomeone: Bool { Self.someone.matches(plain) }

    /// What somebody else did.
    var isSomeoneElses: Bool { Self.others.matches(plain) }

    var stems: [String] { words.map(\.stem) }

    private static let negation = Pattern(#"\b(didnt|did not|havent|have not|hasnt|couldnt|could not|cant|cannot|wasnt able|not able|wont|will not|wouldnt|never|skip|skipped|skipping|miss|missed|failed|forgot|no time|not|avoided|without|stayed off|stayed away|too \w+ to)\b|^(i )?(had )?no\b|\bno (\w+ )?\w+ing\b"#)
    private static let intention = Pattern(#"\b(ill|i will|im going to|going to|gonna|about to|need to|needs to|have to|has to|ive got to|gotta|should|want to|wanna|plan to|planning|thinking|almost|nearly|halfway|half way|trying to|try to|tomorrow|later|next (week|month|time|year)|remind|hope to|might|supposed to|would like|id like|id love|yet to|still have|meant to|meaning to|tonight im|tonight i am|im (\w+ )?\w+ing [\w ]*tonight|if i|when i|going for)\b|^maybe (i|ill)\b|\?$"#)
    private static let past = Pattern(#"\b(ran|did|went|got|wrote|swam|rode|slept|drank|ate|took|made|paid|sat|met|drew|sang|i|im|ive)\b|\b\w{3,}ed\b"#)

    init(_ said: String) {
        self.said = said.trimmingCharacters(in: CharacterSet(charactersIn: " ,;.!"))
        plain = Words.plain(said) + (said.hasSuffix("?") ? "?" : "")
        whole = plain
        // "Instead of ordering out" is the part that did not happen.
        if let other = plain.range(of: "instead of") { plain = String(plain[..<other.lowerBound]) }
        words = Words.of(plain)
        daysAgo = nil
        isNegated = Self.negation.matches(plain)
        isIntended = Self.intention.matches(plain)
    }

    /// Whether it says who did it or that it is done, so a "didn't" before it
    /// does not reach it.
    var standsAlone: Bool { Self.past.matches(plain) }

    private static let breaks = Pattern(#"[;!]+|\?+|\.(?!\d)|,(?!\d{3})|\b(and then|and also|and|then|(?<!\bi )also|plus)\b(?! a half\b)|(?<=\s)(?=(sorry|i meant?|no wait|oops|make that)\b)|(?<=\d\s)(?=(not|no|actually)\b)|(?<=\s)(?=actually (it was|its|make it|more like)\b)"#)
    private static let turns = Pattern(#"\b(but|however|although|though|except)\b"#)
    private static let scaleBefore = Pattern(#"\b(hundred|thousand)\s*$"#)
    /// A past tense that starts a new activity when dictation left out the comma.
    private static let starts = Pattern(#"(?<=\S\s)(?<!\b(i|ive|just|finally|also|then|and|have|had|not|never|didnt|havent|hasnt|actually|almost|nearly|to|be|been|get|half|skipped|my|the|a|he|she|they|sister|brother|wife|husband|friend|son|daughter|boss|roommate|partner|neighbor|coworker|bucks|dollars)\s)\b(ran|jogged|weighed|finished|saved|meditated|hiked|swam|biked|walked|lifted|called|wrote|journaled|stretched|cooked|practiced|did|went|moved)\b"#)

    /// Cuts at the words and marks that part one thing from the next, keeping
    /// the groups that a "but" holds apart.
    static func split(_ text: String) -> [[String]] {
        cut(text, at: turns, keeping: false).map { group in
            var parts: [String] = []
            for part in cut(group, at: breaks, keeping: true) {
                // "a hundred and twenty" is one number.
                if let last = parts.last, scaleBefore.matches(last), Words.of(part).first?.value != nil {
                    parts[parts.count - 1] = last + " and " + part
                } else {
                    parts += cut(part, at: starts, keeping: false, keepingMatch: true)
                }
            }
            return parts
        }
    }

    private static func cut(_ text: String, at pattern: Pattern, keeping: Bool, keepingMatch: Bool = false) -> [String] {
        var parts: [String] = []
        var rest = text
        var held = ""
        while let match = pattern.first(in: rest) {
            let before = held + String(rest[..<match.range.lowerBound])
            let mark = keeping && match.groups[0].hasPrefix("?") ? "?" : ""
            if !before.trimmingCharacters(in: .whitespaces).isEmpty { parts.append(before + mark) }
            held = keepingMatch ? match.groups[0] : ""
            rest = String(rest[match.range.upperBound...])
            // A lookbehind cannot see across a cut.
            if keepingMatch, let next = pattern.first(in: held + rest), next.range.lowerBound == next.range.upperBound { break }
        }
        let tail = held + rest
        if !tail.trimmingCharacters(in: .whitespaces).isEmpty { parts.append(tail) }
        return parts
    }
}
