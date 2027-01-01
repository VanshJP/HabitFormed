import Foundation

/// An amount that piles up in sittings of different sizes: hours, pages,
/// words. A step counts a usual sitting, and the number holds the real one.
nonisolated extension Guide {
    static let totalTrails: [Trail] = [
        // More than anyone walks in a day, so it is all of them together.
        Trail("allsteps", #"\b(\d{6,}|\d{3},\d{3}|\d{1,3}(,\d{3}){2,}|\d{3,} ?k|\d+(\.\d+)? ?(m|mil|million)) steps\b"#, veto: #"\b(a|per|each|every) ?(day|week)\b|\bdaily\b"#) { o in
            let target = min(max(o.amount ?? 1_000_000, 100_000), 100_000_000), number = Climb.Number(unit: "steps", start: 0, target: target)
            return Outline(name: number.text(target), style: .fills, legs: [.often("Walk for 30 minutes", 90, o.pace(5), "After a meal is an easy time", health: .walk)], number: number)
        },
        // Enough for many sittings: "read for 20 minutes" is a habit, not a total.
        Trail("total", #"\b(\d{2,}|\d{1,3},\d{3}|\d+ ?k) (more )?hours\b|\b([3-9]\d\d|\d{4,}|\d{1,3},\d{3}|\d+ ?k) (more )?minutes\b|\b([2-9]\d\d|\d{4,}|\d{1,3},\d{3}|\d+ ?k) (more )?pages\b|\b([5-9],\d{3}|\d{2,3},\d{3}|[5-9]\d{3}|\d{5,}|([5-9]|\d{2,}) ?k) (more )?words\b|\b(\d{1,3},\d{3}|\d{4,}|\d+ ?k) (push ?ups|pull ?ups|sit ?ups|squats)\b|\b\d{3,} (push ?ups|pull ?ups|sit ?ups|squats) (in )?total\b"#,
              veto: #"\b(a|per|each|every) (day|night)\b|\b(daily|nightly|sleep|screen|phone|down to|under|less|in a row|wpm|a minute|per minute)\b"#) { o in
            let target = min(max(o.amount ?? 100, 1), 10_000_000)
            let said = Pattern(#"\b(hours|pages|words|minutes|push ?ups|pull ?ups|sit ?ups|squats)\b"#).first(in: o.words)?[1] ?? "hours"
            let unit = said.hasPrefix("push") ? "push ups" : said.hasPrefix("pull") ? "pull ups" : said.hasPrefix("sit") ? "sit-ups" : said
            let verb = [("meditat", "Meditate"), ("\\bread", "Read"), ("writ", "Write"), ("practi|\\bplay", "Practice"), ("stud", "Study"),
                        ("volunteer", "Volunteer"), ("train", "Train"), ("draw|sketch", "Draw"), ("\\bcod(e|ing)\\b", "Code")]
                .first { o.says($0.0) }?.1
            let sizes: [Double] = switch unit {
            // A shift is not half an hour.
            case "hours" where verb == "Volunteer": [2, 3, 4]
            case "hours": [0.5, 1, 2, 3, 4]
            case "pages": [20, 30, 50, 100, 200]
            case "words": [500, 1_000, 2_000, 3_000]
            case "minutes": [10, 20, 30, 60, 120]
            default: [30, 50, 100, 200]
            }
            let start = Camps.start(o.startingAt, toward: target)
            let room = max(o.weeks - Climb.Leg(title: "").weeks, 1.0 / 7)
            let usual = sizes.first { (target - start) / $0 <= room * Double(o.pace(5)) } ?? sizes.last ?? 1
            return tally(o, unit: unit, target: target, first: .once("Pick a time for it"), usual: usual) { each in
                switch unit {
                case "hours":
                    let size = each == 0 ? "30 minutes" : each == 1 ? "1 hour" : "\(each) hours"
                    return "\(verb.map { "\($0) for" } ?? "Put in") \(size)"
                case "minutes": return "\(verb.map { "\($0) for" } ?? "Put in") \(each) minutes"
                case "pages": return "\(verb ?? "Read") \(each) pages"
                case "words": return "\(verb ?? "Write") \(each) words"
                default: return "Do \(each) \(unit.replacingOccurrences(of: " ups", with: "-ups"))"
                }
            }
        },
    ]
}
