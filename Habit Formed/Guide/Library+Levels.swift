import Foundation

/// A number that is read off and goes up or down. Its steps are what move it,
/// and only the reading takes it through.
nonisolated extension Guide {
    static let levelTrails: [Trail] = [
        Trail("time", "^(?=.*\\b\(racePattern)\\b).*(?:\(clockPattern))") { o in
            let target = o.wish.clock ?? 1_800
            let isLong = o.says("\\b(marathon|half)\\b"), swims = o.says("\\bswim")
            let race = o.says("half") ? "Half" : o.says("marathon") ? "Marathon"
                : Pattern(#"\b(\d+) ?k\b"#).first(in: o.words).map { "\($0[1])k" } ?? (o.says("mile") ? "Mile" : swims ? "Swim" : "Race")
            let actions = swims ? ["Swim for 20 minutes", "Swim 8 fast lengths", "Swim at goal pace", "Swim it for time"]
                : isLong ? ["Run 5 easy miles", "Run 4 miles at goal pace", "Run 10 easy miles", "Run 8 miles, end fast"]
                : ["Run 2 easy miles", "Run 6 fast 400s", "Run 2 miles at goal pace", "Run 3 miles, end fast"]
            let guess = (target * 1.2 / 10).rounded() * 10
            let start = o.startingAt.flatMap { $0 > target && $0 < target * 4 ? $0 : nil } ?? guess
            let legs = actions.enumerated().map { i, action in
                Draft.often(action, 9, o.pace(3), i == 0 ? "Slow enough to talk" : "", health: swims ? .swim : .run)
            }
            return levelled(o, unit: Climb.Number.time, start: start, target: target, name: "\(race) \(Climb.Number.clock(target).replacingOccurrences(of: #"^(\d+:\d\d):00$"#, with: "$1", options: .regularExpression))",
                            round: target >= 3_600 ? 60 : 5, first: .once("Time yourself once"), legs: legs)
        },
        Trail("heart", #"\b(resting heart rate|resting hr|heart rate|blood pressure|cholesterol|a1c|blood sugar)\b.*\d"#) { o in
            let target = o.amount ?? 60
            let heart = o.says("heart|\\bhr\\b")
            let start = o.startingAt.flatMap { $0 > target ? $0 : nil } ?? (target * 1.15).rounded()
            let name = heart ? "Resting \(Int(min(target, 999)))" : o.says("pressure") ? "Blood pressure" : o.says("cholesterol") ? "Cholesterol" : "Blood sugar"
            return levelled(o, unit: heart ? "bpm" : "points", start: start, target: target, name: name,
                            first: .once("Get a first reading", "Same time of day each time"), legs: [
                .often("Walk for 30 minutes", 30, o.pace(5), "After dinner is an easy time", health: .walk),
                .often("Do 20 minutes of cardio", 24, 3, "You can still talk"),
                .often("Cook dinner at home", 24, 4),
                .often("Be in bed by 11", 30, 7),
            ])
        },
        Trail("vo2", #"\bvo2( ?max)?\b.*\b\d|\b\d.*\bvo2( ?max)?\b"#) { o in
            let target = min(max(o.amount ?? 50, 15), 95)
            let start = o.startingAt.flatMap { $0 < target ? $0 : nil } ?? (target * 0.8).rounded()
            return levelled(o, unit: Climb.Number.vo2, start: start, target: target, name: "VO2 max \(Int(target))",
                            first: .once("Look up your VO2 max", "A watch works it out on a run"), legs: [
                .often("Run for 30 minutes", 24, o.pace(3), "Slow enough to talk", health: .run),
                .often("Run 4 fast minutes, 4 times", 12, 1, "Walk 3 minutes between", health: .run),
                .often("Run for 45 minutes", 24, 3, health: .run),
                .often("Run 5 fast minutes, 4 times", 12, 1, health: .run),
            ])
        },
        // "Sleep 8 hours a night" is done each night. An average is where it stands.
        Trail("nights", #"\b(avg|average|averaging)\b.*\b\d.*\b(sleep|a night)\b|\bsleep\b.*\b(avg|average)\b.*\d"#) { o in
            let target = min(max(o.amount ?? 7, 3), 12)
            return Outline(name: "\(target.formatted()) hours of sleep", style: .fills, legs: [.often("Be in bed on time", 60, 7, "Same wake time on weekends helps most")],
                           number: .init(unit: Climb.Number.average, start: 0, target: target))
        },
        Trail("credit", #"\bcredit score\b.*\d|\d.*\bcredit score\b"#) { o in
            let target = min(max(o.amount ?? 760, 350), 900)
            let start = o.startingAt.flatMap { $0 >= 300 && $0 < target ? $0 : nil } ?? target - 80
            return levelled(o, unit: "points", start: start, target: target, name: "Credit \(Int(target))",
                            first: .once("Check your credit report", "It is free once a year"), legs: [
                .often("Pay every bill on time", 12, 1, "Set each one to autopay"),
                .often("Pay a bit off a card", 20, 1),
                .often("Check your card balance", 20, 1, "Under a third of the limit helps"),
                .often("Check your score", 12, 1),
            ])
        },
        Trail("screen", #"\b(screen ?time|phone (time|use))\b.*\d ?(hours?|hrs?|h|minutes?)\b|\d ?(hours?|h|minutes?)\b.*\bscreen ?time\b"#) { o in
            let target = o.amount ?? 2
            let unit = o.says("minute") ? "minutes" : "hours"
            let start = o.startingAt.flatMap { $0 > target ? $0 : nil } ?? target + (unit == "hours" ? 3 : 90)
            return levelled(o, unit: unit, start: start, target: target, name: "Less screen", round: unit == "hours" ? 0.5 : 5,
                            first: .once("Delete one app", "You can still use it on a computer"), legs: [
                .often("Charge phone in kitchen", 21, 7, "Get a cheap alarm clock if you need one"),
                .often("Spend an hour phone free", 30, 7),
                .often("Leave your phone at home", 16, 3, "A short walk is enough"),
                .often("Set a limit for one app", 8, 2),
            ])
        },
    ]

    /// Last of all but counts: "get my X to 20" for any X there is no trail for.
    static let goingTrails: [Trail] = [
        Trail("going", #"\bfrom [$€£]? ?\d.*\bto [$€£]? ?\d|^(lower|reduce|decrease|bring down|raise|increase|improve|boost|get) (my )?[a-z ]+?(down |up )?(to|under|below|over|above) [$€£]? ?\d[\d,.]*( [a-z]+)?$"#,
              veto: #"\b(a|per|each) (day|week)\b"#) { o in
            let target = o.amount ?? 10
            let isDown = o.wish.from.map { $0 > target } ?? o.says(#"^(lower|reduce|decrease|bring down)\b|\b(down to|under|below)\b|\bhandicap\b"#)
            let start = o.startingAt.flatMap { isDown ? ($0 > target ? $0 : nil) : ($0 < target ? $0 : nil) }
                ?? (isDown ? (target * 1.25).rounded(.up) : (target * 0.75).rounded(.down))
            let thing = Pattern(#"^(?:[a-z]+ )+?(?:my )?([a-z]+(?: [a-z]+)?) (?:from|down|up|to|under|below|over|above)\b"#).first(in: o.words)?[1]
            let name = shortName(thing ?? o.wish.title)
            return levelled(o, unit: o.unit, start: start, target: target, name: "\(name) \(target.formatted(.number.precision(.fractionLength(0))))",
                            first: .once("Write down where you are"), legs: [
                .often("Spend 30 minutes on it", 20, o.pace(3), "Same days each week helps"),
                .often("Work on the weakest part", 20, o.pace(3)),
                .often("Spend 45 minutes on it", 20, o.pace(3)),
                .often("Check what is working", 8, 1),
            ])
        },
    ]

    /// Camps a quarter of the way apart, the number asked for unless it was said.
    static func levelled(_ o: Order, unit: String, start: Double, target: Double, name: String, round: Double = 1,
                         first: Draft, legs: [Draft]) -> Outline {
        let gates = Camps.quarters(from: start, to: target, round: round)
        let camps = zip(gates, legs.suffix(gates.count)).map { gate, leg in
            var leg = leg
            leg.gate = gate
            return leg
        }
        return Outline(name: name, style: .ends, legs: [first] + camps, number: .init(unit: unit, start: start, target: target), asksStart: true)
    }
}
