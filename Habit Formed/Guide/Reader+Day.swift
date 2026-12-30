import Foundation

nonisolated extension Guide {
    private static let months = #"(january|february|march|april|may|june|july|august|september|october|november|december|jan|feb|mar|apr|jun|jul|aug|sept|sep|oct|nov|dec)\b\.?"#
    private static let lead = #"(?:\b(?:by|in|on|before|until|till|come|for|this|next|around|during)\s+(?:the\s+)?(?:(?:end|start|middle)\s+of\s+)?(?:next\s+)?)"#

    private static let birthday = Pattern(#"\b(?:by|before|for|on|until)\s+(?:my|his|her|their|our)\s+(?:\w+\s+){0,2}?(?:birthday|bday|wedding|anniversary)\b"#)
    private static let yearEndWords = Pattern(#"\b(?:(?:by|before|at)\s+)?(?:the\s+)?(?:end\s+of\s+(?:the\s+|this\s+)?year|year'?s?\s+end|new\s+year'?s?(?:\s+eve)?)\b|\b(?:(?:by|before)\s+)?this\s+year\b"#)
    private static let nextYear = Pattern(#"\b(?:(?:by|before|sometime)\s+)?next\s+year\b"#)
    private static let span = Pattern(#"\b(?:in|within|over)\s+(?:the\s+next\s+)?(\d{1,3}|a|an|one|two|three|four|five|six|seven|eight|nine|ten|twelve|a few|a couple of)\s+(day|week|month|year)s?\b"#)
    private static let endOfMonth = Pattern(#"\b(?:by|before|at)\s+(?:the\s+)?end\s+of\s+(?:the|this|next)\s+month\b"#)
    private static let slashed = Pattern(#"(?:\b(?:by|on|before)\s+)?\b(1[0-2]|0?[1-9])/(3[01]|[12]\d|0?[1-9])(?:/(\d{4}|\d{2}))?\b"#)
    private static let monthDay = Pattern("(?:\(lead))?\\b\(months)\\s*(3[01]|[12]\\d|0?[1-9])(?:st|nd|rd|th)?\\b(?!,\\d)(?:,?\\s*(20\\d\\d))?")
    private static let dayMonth = Pattern("(?:\(lead))?\\b(3[01]|[12]\\d|0?[1-9])(?:st|nd|rd|th)?\\s+(?:of\\s+)?\(months)(?:,?\\s*(20\\d\\d))?")
    private static let ledMonth = Pattern("\(lead)\(months)(?:,?\\s*(20\\d\\d))?")
    private static let lastMonth = Pattern(#"(?<=\s)(january|february|april|june|july|august|september|october|november|december)(?:\s+(20\d\d))?\s*[.!]?\s*$"#)
    private static let seasons = Pattern(#"\b(by|before|this|in|next|for|during)\s+(?:the\s+|next\s+)?(spring|summer|fall|autumn|winter|christmas|thanksgiving)\b"#)
    private static let year = Pattern(#"(?:\b(by|in|before|for|during)\s+)?(?<![$€£\d,.])\b(20[2-4]\d)\b(?![,.]?\d)(?!\s*(?:dollars|bucks|steps|users|miles|km|followers|words|pages))"#)

    /// The day named in the text, and the text without it.
    static func takeDay(from text: String, start: Date, calendar: Calendar) -> (Date?, String) {
        var rest = text
        var day: Date?
        let today = calendar.startOfDay(for: start)
        let now = calendar.component(.year, from: start)

        func take(_ pattern: Pattern, _ date: (Pattern.Match) -> Date?) {
            guard day == nil, let match = pattern.first(in: rest), let found = date(match) else { return }
            day = found
            rest.replaceSubrange(match.range, with: " ")
        }
        /// A day of a month, in the year said or the next time it comes. A
        /// day of nil is the month's last.
        func on(_ month: Int, _ number: Int?, _ said: Int?) -> Date? {
            for year in said.map({ [$0, now, now + 1] }) ?? [now, now + 1] {
                guard let first = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
                      let length = calendar.range(of: .day, in: .month, for: first)?.count,
                      let date = calendar.date(byAdding: .day, value: min(number ?? length, length) - 1, to: first),
                      // A month nearly over is meant next year.
                      let soon = calendar.date(byAdding: .day, value: number == nil ? 14 : 0, to: today),
                      date > soon else { continue }
                return date
            }
            return nil
        }
        func month(_ name: String) -> Int {
            let names = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
            return (names.firstIndex(of: String(name.lowercased().prefix(3))) ?? 11) + 1
        }

        // The month is part of its name, so it stays in the words.
        if Pattern(#"\bdry january\b"#).matches(rest) { day = on(1, nil, nil) }
        if let match = birthday.first(in: rest) { rest.replaceSubrange(match.range, with: " ") }
        take(span) { match in
            let words = ["a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7,
                         "eight": 8, "nine": 9, "ten": 10, "twelve": 12, "a few": 3, "a couple of": 2]
            guard let count = Int(match[1]) ?? words[match[1].lowercased()], count > 0 else { return nil }
            let unit: (Calendar.Component, Int) = switch match[2].lowercased() {
            case "day": (.day, 1)
            case "week": (.day, 7)
            case "month": (.month, 1)
            default: (.year, 1)
            }
            return calendar.date(byAdding: unit.0, value: min(count, unit.0 == .year ? 5 : 730) * unit.1, to: today)
        }
        take(endOfMonth) { match in
            let next = match[0].lowercased().contains("next") ? 1 : 0
            // On the last day itself, the month to come is meant.
            return (next...1).lazy.compactMap { ahead in
                calendar.date(byAdding: .month, value: ahead, to: today).flatMap { calendar.dateInterval(of: .month, for: $0) }
                    .flatMap { calendar.date(byAdding: .day, value: -1, to: $0.end) }
            }.first { $0 > today }
        }
        take(slashed) { match in
            let said = Int(match[3]).map { $0 < 100 ? $0 + 2000 : $0 }
            return on(Int(match[1]) ?? 1, Int(match[2]), said)
        }
        take(monthDay) { on(month($0[1]), Int($0[2]), Int($0[3])) }
        take(dayMonth) { on(month($0[2]), Int($0[1]), Int($0[3])) }
        take(ledMonth) { match in
            let before = match[0].lowercased().hasPrefix("before")
            let number = month(match[1])
            guard before, let end = on(number, nil, Int(match[2])),
                  let first = calendar.date(from: calendar.dateComponents([.year, .month], from: end)),
                  let eve = calendar.date(byAdding: .day, value: -1, to: first), eve > today
            else { return on(number, match[0].lowercased().contains("start of") ? 1 : nil, Int(match[2])) }
            return eve
        }
        take(lastMonth) { on(month($0[1]), nil, Int($0[2])) }
        take(seasons) { match in
            let before = match[1].lowercased() == "before"
            let (m, d): (Int, Int) = switch match[2].lowercased() {
            case "spring": before ? (3, 20) : (5, 31)
            case "summer": before ? (6, 20) : (8, 31)
            case "fall", "autumn": before ? (9, 21) : (11, 30)
            case "winter": before ? (12, 20) : (12, 31)
            case "thanksgiving": (11, 25)
            default: (12, 24)
            }
            return on(m, d, nil)
        }
        take(nextYear) { _ in yearEnd(now + 1, calendar, start) }
        take(yearEndWords) { _ in yearEnd(Season.upcoming(from: start, calendar: calendar), calendar, start) }
        take(year) { match in
            guard let said = Int(match[2]), said >= now else { return nil }
            return yearEnd(max(said - (match[1].lowercased() == "before" ? 1 : 0), now), calendar, start)
        }
        // "by June 2027" may leave nothing but the year behind.
        if day != nil, let match = year.first(in: rest), !match[1].isEmpty { rest.replaceSubrange(match.range, with: " ") }
        return (day, rest.trimmingCharacters(in: .whitespaces))
    }

    static func yearEnd(_ year: Int, _ calendar: Calendar, _ start: Date) -> Date {
        calendar.date(from: DateComponents(year: year, month: 12, day: 31)) ?? start.addingTimeInterval(86_400 * 365)
    }
}
