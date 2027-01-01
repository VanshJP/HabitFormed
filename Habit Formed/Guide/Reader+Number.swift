import Foundation

nonisolated extension Guide {
    static let cadencePattern = Pattern(#"\b(?:(\d|once|twice|thrice)\s*(?:times|time|x|days|nights)?\s*(?:a|per|each|every|/)\s*(?:week|wk)|(\d)\s*x\s*(?:weekly)?\b|(every ?day|daily|each day|every (?:morning|night|evening)|each (?:morning|night)|nightly|a day\b|per day)|(every other day)|(weekly|every week|once a week)|(on weekends|every weekend))"#)

    static func cadence(in words: String) -> Int? {
        guard let match = cadencePattern.first(in: words) else { return nil }
        if !match[1].isEmpty {
            return min(max(["once": 1, "twice": 2, "thrice": 3][match[1]] ?? Int(match[1]) ?? 1, 1), 7)
        }
        if let times = Int(match[2]) { return min(max(times, 1), 7) }
        if !match[3].isEmpty { return 7 }
        if !match[4].isEmpty { return 3 }
        return match[6].isEmpty ? 1 : 2
    }

    private static let wholeMonth = Pattern(#"\b(no|dry|sober) [a-z]+ month\b|\b(a|1|one) month (of no|without)\b"#)
    private static let challenge = Pattern(#"\b(\d{1,3}) ?days? (?:of|without|no|straight|in a row|challenge|sober|\w+ challenge)\b|\b(\d{1,3}) day\b|\bfor (\d{1,3}) days\b"#)

    static func challengeDays(in words: String) -> Int? {
        if wholeMonth.matches(words) { return 30 }
        guard let match = challenge.first(in: words),
              let days = (1...3).compactMap({ Int(match[$0]) }).first, days >= 7 else { return nil }
        return days
    }

    private static let number = Pattern(#"([$€£]\s?)?(?<![a-z0-9.,])(\d{1,3}(?:,\d{3})+|\d+)(\.\d+)?(?:\s?(k|m|mm|grand|thousand|million|mil)\b)?(\s?%)?"#)
    private static let unit = Pattern(#"^\s*(?:(?:more|new|total|monthly|weekly|daily|active|paying|real|extra|of|the|different|email|youtube|instagram|tiktok|twitter|app)\s+){0,3}(users|user|customers|customer|clients|client|subscribers|subs|followers|downloads|signups|sign ups|members|books|book|pounds|pound|lbs|lb|kilograms|kilos|kg|miles|mile|mi|kilometers|kilometres|km|body ?fat|bf|pages|words|countries|country|states|parks|national parks|places|cities|push ?ups|pull ?ups|chin ?ups|steps|hours|dollars|bucks|usd|euros|friends|visitors|views|sales|orders|songs|recipes|paintings|drawings|posts|videos|episodes|mountains|peaks|races)\b"#)

    private static let canonical: [String: String] = [
        "user": "users", "customer": "customers", "client": "clients", "subs": "subscribers", "sign ups": "signups",
        "book": "books", "pound": "lb", "pounds": "lb", "lbs": "lb", "kilograms": "kg", "kilos": "kg",
        "mile": "miles", "mi": "miles", "kilometers": "km", "kilometres": "km", "body fat": "%", "bodyfat": "%", "bf": "%",
        "country": "countries", "national parks": "parks", "pushups": "push ups", "push up": "push ups",
        "pullups": "pull ups", "dollars": "$", "bucks": "$", "usd": "$", "euros": "€",
    ]

    /// The goal's number: the one with a unit or money sign, else the largest
    /// said bare.
    static func amount(in words: String) -> Wish.Amount? {
        var rest = words[...]
        var bare: Wish.Amount?
        var round = 0
        while round < 6, let match = number.first(in: String(rest)) {
            round += 1
            let text = String(rest)
            let after = String(text[match.range.upperBound...])
            rest = after[...]
            let digits = match[2].replacingOccurrences(of: ",", with: "") + match[3]
            guard var value = Double(digits), value > 0 else { continue }
            let scale = match[4].lowercased()
            if ["k", "grand", "thousand"].contains(scale) { value *= 1_000 }
            if ["m", "mm", "million", "mil"].contains(scale) { value *= 1_000_000 }
            value = min(value, 1e10)
            let money = match[1].trimmingCharacters(in: .whitespaces)
            if !money.isEmpty { return .init(value: value, unit: money) }
            let said = unit.first(in: after).map { $0[1] } ?? ""
            let named = canonical[said] ?? said
            if !match[5].isEmpty { return .init(value: value, unit: "%") }
            if !named.isEmpty { return .init(value: value, unit: named) }
            // A year or a day of a month is no number to reach.
            if value > (bare?.value ?? 0), !(2024...2040).contains(value) || !scale.isEmpty { bare = .init(value: value, unit: "") }
        }
        return bare
    }

    private static let fromTo = Pattern(#"\bfrom ((?:[$€£] ?)?\d[\d,]*(?:\.\d+)?(?: ?k\b)?(?: ?%| ?(?:lbs?|pounds|kg|kilos|percent|followers|users|subscribers|hours?)\b)?) (?:down |up )?to (?=[$€£]? ?\d)"#)

    /// The number to reach, and where it stands when that was said too.
    static func levels(in words: String) -> (Wish.Amount?, Double?) {
        guard let match = fromTo.first(in: words) else { return (amount(in: words), nil) }
        var rest = words
        rest.removeSubrange(match.range)
        let from = amount(in: match[1])
        var target = amount(in: rest)
        if target?.unit.isEmpty == true { target?.unit = from?.unit ?? "" }
        return (target, from?.value ?? 0)
    }
}
