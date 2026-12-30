import Foundation

/// The day words name, as days before today. Never the future.
nonisolated enum HeardDay {
    private static let weekdays = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
    private static let vague = Pattern(#"\b(thanksgiving|easter|the other day|last (week|month)|weeks? ago)\b"#)
    /// The month and day of those that never move.
    private static let holidays = ["christmas eve": (12, 24), "christmas": (12, 25), "day after christmas": (12, 26),
                                   "new years eve": (12, 31), "new years": (1, 1), "halloween": (10, 31)]
    private static let named = weekdays + ["yesterday", "today"]
    private static let pattern = Pattern(#"\b(?:(day before yesterday)|(yesterday|last night)|(today|this morning|this afternoon|this evening|tonight|just now)|(\d+) days? ago|(?:on |(last )|this )?(sunday|monday|tuesday|wednesday|thursday|friday|saturday)s?(?: morning| afternoon| evening| night)?|(?:on )?(?:the )?(day after christmas|christmas eve|christmas|new years eve|new years|halloween)(?: day| morning| night)?)\b"#)

    /// A day it cannot place, or more than one at once.
    static func isUnsure(_ plain: String) -> Bool {
        vague.matches(plain) || named.count { Pattern(#"\b"# + $0 + #"\b"#).matches(plain) } > 1
    }

    static func find(in plain: String, today: Date, calendar: Calendar) -> (ago: Int, atEnd: Bool, atStart: Bool)? {
        let digits = Words.of(plain).map(\.text).joined(separator: " ")
        guard let match = pattern.first(in: digits) else { return nil }
        let atEnd = match.range.upperBound == digits.endIndex
        let atStart = match.range.lowerBound == digits.startIndex
        var ago = 0
        if !match[1].isEmpty { ago = 2 }
        else if !match[2].isEmpty { ago = 1 }
        else if let count = Int(match[4]) { ago = min(count, 60) }
        else if let index = weekdays.firstIndex(of: match[6]) {
            ago = (calendar.component(.weekday, from: today) - 1 - index + 7) % 7
            if ago == 0, !match[5].isEmpty { ago = 7 }
        } else if let (month, day) = holidays[match[7]] {
            let last = calendar.nextDate(after: calendar.date(byAdding: .day, value: 1, to: today) ?? today,
                                         matching: DateComponents(month: month, day: day), matchingPolicy: .nextTime, direction: .backward)
            ago = last.map { calendar.days(from: $0, to: today) } ?? 0
        }
        return (ago, atEnd, atStart)
    }
}
