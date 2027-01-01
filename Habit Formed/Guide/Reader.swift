import Foundation

nonisolated extension Guide {
    static func read(_ text: String, from start: Date, calendar: Calendar = .current) -> Wish {
        // No goal is longer than this, and it keeps every pattern quick.
        let typed = atLeast.replacing(in: String(text.prefix(160)).replacingOccurrences(of: "’", with: "'"), with: "")
        let (day, undated) = takeDay(from: filler.replacing(in: typed, with: ""), start: start, calendar: calendar)
        let title = tidy(undated.isEmpty ? typed : undated)
        let words = bare(title)
        var wish = Wish(title: title, words: words, summitOn: day ?? yearEnd(season(start, calendar), calendar, start), saidDay: day != nil)
        wish.perWeek = cadence(in: words)
        (wish.amount, wish.from) = levels(in: Self.cadencePattern.replacing(in: words, with: " "))
        wish.clock = clock(in: words)
        // "30 days without caffeine" runs thirty days.
        if day == nil, let days = challengeDays(in: words),
           let end = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: start)) {
            wish.summitOn = end
            wish.saidDay = true
            wish.perWeek = wish.perWeek ?? 7
        }
        return wish
    }

    /// "≥50" is 50: a goal is always at least that.
    private static let atLeast = Pattern(#"[≥≤~]\s*|[<>]=?\s*(?=\d)"#)
    /// What dictation leaves in.
    private static let filler = Pattern(#"\b(um+|uh+)\b,?\s*|(?<=\bto |\bin )like\s+"#)

    private static func season(_ date: Date, _ calendar: Calendar) -> Int { Season.upcoming(from: date, calendar: calendar) }

    private static let lead = Pattern(#"^\s*(?:(?:this year|next year|my goal is|my goal|goal|i want|i wanna|i would like|i'?d like|i will|i'?m going|i'?m gonna|i'?m trying|i need|i'd love|i want for myself)\b[\s:,]*(?:to\b|is to\b)?|to\b)\s*"#)
    private static let spaces = Pattern(#"\s+"#)
    private static let dangling = Pattern(#"[\s,]+(?:by|in|on|before|for|until|and)?[\s.,!?;:]*$"#)
    private static let proper = Pattern(#"\b(rainier|kilimanjaro|whitney|fuji|everest|elbrus|denali|shasta|matterhorn|spanish|french|german|italian|japanese|korean|mandarin|chinese|portuguese|arabic|russian|hindi|gujarati|english|japan|italy|france|spain|iceland|europe|asia|africa|india|mexico|peru|greece|ireland|scotland|portugal|thailand|swift|python|javascript)\b"#)
    private static let mount = Pattern(#"\b(mount|mt\.?)\s+([a-z])([a-z]+)"#)

    static func tidy(_ text: String) -> String {
        var title = spaces.replacing(in: text, with: " ").trimmingCharacters(in: .whitespaces)
        for _ in 0..<3 { title = lead.replacing(in: title, with: "") }
        title = dangling.replacing(in: title, with: "").trimmingCharacters(in: .whitespaces)
        if title == title.uppercased() { title = title.lowercased() }
        if let match = mount.first(in: title), match[2] == match[2].lowercased() {
            let head = match[1].lowercased() == "mount" ? "Mount" : "Mt."
            title.replaceSubrange(match.range, with: "\(head) \(match[2].uppercased())\(match[3])")
        }
        var from = title.startIndex
        while let match = proper.first(in: String(title[from...])) {
            let found = String(title[from...])
            let offset = title.distance(from: title.startIndex, to: from) + found.distance(from: found.startIndex, to: match.range.lowerBound)
            let lower = title.index(title.startIndex, offsetBy: offset)
            title.replaceSubrange(lower...lower, with: title[lower].uppercased())
            from = title.index(lower, offsetBy: match.groups[0].count)
        }
        title = title.replacingOccurrences(of: " i ", with: " I ")
        for (plain, brand) in [("tiktok", "TikTok"), ("youtube", "YouTube"), ("instagram", "Instagram"), ("inca trail", "Inca Trail")] {
            title = title.replacingOccurrences(of: plain, with: brand)
        }
        return title.prefix(1).uppercased() + title.dropFirst()
    }

    private static let apostrophes = Pattern("['`]")
    private static let punctuation = Pattern(#"[^a-z0-9$€£%.,:/ ]|(?<![0-9])[.,:]|[.,:](?![0-9])"#)

    /// Lower case, no punctuation but what numbers need, small number words
    /// as digits (dictation writes "twenty pounds").
    static func bare(_ text: String) -> String {
        var words = apostrophes.replacing(in: text.lowercased().folding(options: .diacriticInsensitive, locale: nil), with: "")
        words = punctuation.replacing(in: words, with: " ")
        words = digits(in: words)
        return spaces.replacing(in: words, with: " ").trimmingCharacters(in: .whitespaces)
    }

    private static let numberWords: [String: Double] = [
        "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
        "ten": 10, "eleven": 11, "twelve": 12, "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40,
        "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90,
    ]
    private static let scales: [String: Double] = ["hundred": 100, "thousand": 1_000, "million": 1_000_000]

    private static func digits(in text: String) -> String {
        var out: [String] = []
        var total: Double?
        func flush() {
            if let total { out.append(String(Int(min(total, 1e12)))) }
            total = nil
        }
        let words = text.split(separator: " ").map(String.init)
        for (i, word) in words.enumerated() {
            if let value = numberWords[word] {
                if let t = total, t >= 20, value < 10 { total = t + value } else { flush(); total = value }
            } else if let scale = scales[word], total != nil || (i > 0 && words[i - 1] == "a") {
                if total == nil, out.last == "a" { out.removeLast() }
                total = min((total ?? 1) * scale, 1e12)
            } else {
                flush()
                out.append(word)
            }
        }
        flush()
        return out.joined(separator: " ")
    }
}
