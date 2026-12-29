import Foundation

/// One way to take what was typed: what it becomes, and the words that say
/// so. The add box shows the likeliest and offers the rest as chips.
nonisolated struct GoalReading: Equatable, Sendable, Identifiable {
    /// What a reading makes: something to do on Today, or a goal.
    enum Shape: Equatable, Sendable {
        case habit
        case goal(GoalKind)
    }

    var shape: Shape
    var title: String
    var symbol: String
    var target: Double = 1
    /// The noun after the number: "books", "lb bench", "%".
    var unit = ""
    var health: GoalHealthSource = .none
    var date: Date?
    /// The words `HabitGuess` reads the schedule from, for a habit or a run.
    var habitPhrase = ""
    /// The chip that picks this reading: "Every day", "Count to 20".
    var choice: String
    /// What adding it does, in one line.
    var line: String

    var id: String { choice }

    var isHabit: Bool { shape == .habit }

    /// The same line for a step toward another goal.
    var stepLine: String { line.hasPrefix("A goal") ? "A step" + line.dropFirst("A goal".count) : line }
}

/// Reads any goal as it would be written on paper: "Read 20 books", "Floss
/// twice a week", "Half marathon May 16", "15% body fat", "Learn to swim".
/// Words and patterns only, on every keystroke, so it works offline and says
/// the same thing each time. It can be wrong, so it always returns the other
/// ways to take the words too, likeliest first.
nonisolated enum GoalGuess {
    /// `year` is the one planned, which a date without a year belongs to.
    static func read(_ text: String, year: Int, calendar: Calendar = .current) -> [GoalReading] {
        let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard typed.contains(where: { $0.isLetter || $0.isNumber }) else { return [] }

        let (date, undated) = pullDate(from: typed, year: year, calendar: calendar)
        let phrase = tidy(undated)
        let words = phrase.lowercased()
        let guess = HabitGuess.read(phrase)
        let context = Context(typed: undated.trimmingCharacters(in: .whitespaces), phrase: phrase, words: words, guess: guess, date: date, year: year, calendar: calendar)

        let daily = context.habit(phrase)
        let once = context.once()
        let number = context.number()

        if let run = context.run() { return unique([run, daily, once]) }
        if let average = context.average() { return unique([average, daily]) }
        if guess.frequency != nil || guess.minutes != nil {
            return unique([daily, once])
        }
        if let number {
            // "50 pushups", "8 glasses of water" and "10k steps" are a day's worth.
            let isDailyHealth = guess.source != nil && number.health == .none && !context.isRace
            if context.isDaysWorth || isDailyHealth { return unique([daily, number]) }
            if context.isRace { return unique([once, context.weekly(), daily]) }
            return unique([number, once, daily])
        }
        if guess.source != nil, !context.isRace { return unique([daily, once]) }
        if let abstaining = context.abstaining() { return unique([daily, abstaining, once]) }
        if context.isRoutine { return unique([daily, context.weekly(), once]) }
        return unique([once, daily, context.weekly()])
    }

    private static func unique(_ readings: [GoalReading?]) -> [GoalReading] {
        var seen: Set<String> = []
        return readings.compactMap { $0 }.filter { seen.insert($0.choice).inserted }
    }

    // MARK: - Tidying

    /// Shorthand spelled out the way `HabitGuess` reads it: "≥2 a week" is
    /// "2 times a week", "3 mil" is "3000000".
    private static func tidy(_ text: String) -> String {
        var text = text
        text = replace(#"\s*(≥|>=|≤|<=|\bat least\b|\bmore than\b|\bover\b)\s*(?=\$?\d)"#, in: text, with: " ")
        text = replace(#"(\d+)\s*(?:x|×)?\s*(?:a|per|/)\s*(week|wk)\b"#, in: text, with: "$1 times a week")
        text = replace(#"(?<=\d),(?=\d{3})"#, in: text, with: "")
        for (pattern, factor) in [(#"(\d+(?:\.\d+)?)\s*(?:million|mil|mm)\b|(\d+(?:\.\d+)?)\s*M\b"#, 1_000_000.0)] {
            while let match = first(pattern, in: text, caseless: !pattern.contains("M\\b") || true) {
                let digits = match.groups.compactMap { $0 }.first ?? ""
                // "20m" is minutes; only a capital M, or the word, is a million.
                if match.text.hasSuffix("m"), !match.text.lowercased().contains("mil"), !match.text.hasSuffix("mm") { break }
                text.replaceSubrange(match.range, with: String(format: "%.0f", (Double(digits) ?? 0) * factor))
            }
        }
        return text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    // MARK: - Dates

    private static let months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    private static let monthWord = "(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sept?(?:ember)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)"

    /// Takes a day or a month off the end of the words. A month alone needs a
    /// lead-in ("in May", "by March"), since "march" and "may" are words; it
    /// means that month's last day.
    static func pullDate(from text: String, year: Int, calendar: Calendar = .current) -> (Date?, String) {
        let lead = #"(?:\s*[,(]?\s*\b(?:on|by|in|before|until|for|this)\s+(?:the\s+)?)"#
        let forms: [(pattern: String, month: Int, day: Int?)] = [
            (lead + "?\\b" + monthWord + #"\.?\s+(\d{1,2})(?:st|nd|rd|th)?\b(?:,?\s*20\d\d)?\)?"#, 0, 1),
            (lead + #"?\b(\d{1,2})(?:st|nd|rd|th)?\s+(?:of\s+)?"# + monthWord + #"\b(?:,?\s*20\d\d)?\)?"#, 1, 0),
            (lead + monthWord + #"\b(?:,?\s*20\d\d)?\)?"#, 0, nil),
        ]
        for form in forms {
            guard let match = first(form.pattern, in: text),
                  let name = match.groups[form.month]?.lowercased().prefix(3),
                  let month = months.firstIndex(of: String(name)).map({ $0 + 1 }),
                  let monthStart = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
                  let length = calendar.range(of: .day, in: .month, for: monthStart)?.count else { continue }
            let day = form.day.flatMap { match.groups[$0] }.flatMap { Int($0) } ?? length
            guard (1...length).contains(day) else { continue }
            var rest = text
            rest.replaceSubrange(match.range, with: " ")
            rest = rest.trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: ",-")))
            guard rest.contains(where: \.isLetter) else { continue }
            return (calendar.date(from: DateComponents(year: year, month: month, day: day)), rest)
        }
        // "this year", "by the end of the year": every goal already is.
        return (nil, replace(#"\s*\b(?:this year|in the year|by the end of the year|by year'?s? end|in 20\d\d)\b"#, in: text, with: ""))
    }

    // MARK: - Patterns

    struct Match {
        let text: String
        let groups: [String?]
        let range: Range<String.Index>
    }

    static func first(_ pattern: String, in text: String, caseless: Bool = true) -> Match? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: caseless ? .caseInsensitive : []),
              let found = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(found.range, in: text) else { return nil }
        let groups = (1..<max(found.numberOfRanges, 1)).map { index in
            Range(found.range(at: index), in: text).map { String(text[$0]) }
        }
        return Match(text: String(text[range]), groups: groups, range: range)
    }

    static func replace(_ pattern: String, in text: String, with template: String) -> String {
        text.replacingOccurrences(of: pattern, with: template, options: [.regularExpression, .caseInsensitive])
    }
}
