import Foundation

/// "Post 100 YouTube videos" is one thing done a hundred times, so the step
/// is the thing and each one moves the number.
nonisolated extension Guide {
    static let countTrails: [Trail] = [
        Trail("count", #"^\#(verb) \d[\d,]* ([a-z]+ ){0,3}?(people|[a-z]{2,}s)( (with|to|for|at|in|on|from) [a-z ]+)?$"#,
              veto: #"\d (\w+ ){0,3}?(minutes|hours|days|weeks|months|years|times|reps|sets|calories|steps|miles|kms|lbs|pounds|dollars|words|pages|percent|inches|degrees)\b|^run (?!\d+ (marathons|half|races|10ks|5ks))|^(lose|gain|drop|shed|save|bench|squat|deadlift|sleep|drink|walk|swim|bike|ride|hike|row|jog|earn|raise|spend|be|get to|reach|hit)\b|[$€£]"#) { o in
            let words = counted.first(in: o.wish.title)
            let verb = (words?[1] ?? "Do").lowercased()
            let things = words?[3] ?? "things"
            let target = min(max(monthly(o, o.amount ?? 10), 1), 100_000)
            // Deleting and clearing go a batch at a time.
            let usual: Double = target >= 1_000 ? 100 : 1
            let unit = things.split(separator: " ").last.map(String.init)?.lowercased() ?? ""
            return tally(o, unit: unit, target: target,
                         first: .once(o.says("^(delete|get rid|donate|sell)") ? "Find where they all are" : "Pick the first one"),
                         usual: usual) { sentence(verb, things, each: $0) }
        },
    ]

    private static let verb = "(get rid of|go on|go to|apply to|reach out to|[a-z]+)"
    private static let counted = Pattern("^" + verb + #" (\d[\d,]*) (.+?)( (with|to|for|at|in|on|from) .+)?$"#)

    /// "post" and "YouTube videos" to "Post a YouTube video", or "Post a video"
    /// when that is too long.
    private static func sentence(_ verb: String, _ things: String, each: Int) -> String {
        let many = things.split(separator: " ").map(String.init)
        let last = many.last ?? things
        func said(_ words: [String]) -> String {
            let does = verb.prefix(1).uppercased() + verb.dropFirst()
            guard each == 1 else { return "\(does) \(each) \(words.joined(separator: " "))" }
            let one = (words.dropLast() + [Dial.single(words.last ?? last)]).joined(separator: " ")
            let article = one.first.map { "aeiou".contains($0.lowercased()) } == true && !one.hasPrefix("uni") ? "an" : "a"
            return "\(does) \(article) \(one)"
        }
        // Without the words that only describe them, if need be.
        let whole = said(many), short = said([last])
        if whole.count <= 24 { return whole }
        return short.count <= 26 ? short : "\(verb.prefix(1).uppercased() + verb.dropFirst()) \(each == 1 ? "one" : String(each))"
    }
}
