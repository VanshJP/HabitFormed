import Foundation

/// A time to reach ("sub 4 hour marathon"), which is never a day to be done by:
/// "a 5k in 12 weeks" stays a deadline.
nonisolated extension Guide {
    private static let figure = #"(\d{1,2}(?::\d\d){0,2})"#
    private static let units = #"(hours?|hrs?|h|minutes?|mins?|seconds?|secs?)"#
    static let racePattern = #"(marathon|half|mile|\d+ ?k|\d+ ?m|\d+ meters?|swim)"#
    static let clockPattern = "\\b(?:sub|under|in under|in less than|below|break|breaking) ?\(figure)\\b(?: ?\(units)\\b)?(?: (\\d\\d)\\b)?"
        + "|\\bin \(figure) ?\(units)\\b(?: (\\d\\d)\\b)?"
        + #"|\bin (\d{1,2}(?::\d\d){1,2})\b|\b([2-6]) (?:hour|hr) (?:half )?marathon"#
    private static let clock = Pattern(clockPattern)
    private static let race = Pattern("\\b\(racePattern)\\b")

    static func clock(in words: String) -> Double? {
        guard race.matches(words), let match = clock.first(in: words) else { return nil }
        let said = [match[1], match[4], match[7], match[8]].first { !$0.isEmpty } ?? ""
        let unit = match[2].isEmpty ? match[5] : match[2]
        let extra = Double(match[3].isEmpty ? match[6] : match[3]) ?? 0
        let isLong = Pattern(#"\b(marathon|half)\b"#).matches(words)
        let parts = said.split(separator: ":").compactMap { Double($0) }
        let seconds: Double
        switch parts.count {
        case 3: seconds = parts[0] * 3_600 + parts[1] * 60 + parts[2]
        case 2: seconds = isLong && parts[0] < 7 ? parts[0] * 3_600 + parts[1] * 60 : parts[0] * 60 + parts[1]
        case 1:
            let value = parts[0]
            if unit.hasPrefix("h") || !match[8].isEmpty || unit.isEmpty && isLong && value <= 6 {
                seconds = value * 3_600 + extra * 60
            } else {
                seconds = unit.hasPrefix("s") ? value : value * 60 + extra
            }
        default: return nil
        }
        return seconds > 0 && seconds < 100_000 ? seconds : nil
    }
}
