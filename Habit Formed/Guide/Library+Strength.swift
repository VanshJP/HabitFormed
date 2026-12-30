import Foundation

nonisolated extension Guide {
    static let strengthTrails: [Trail] = [
        Trail("pullup", #"\b(pull ?ups?|chin ?ups?)\b"#) { o in
            let count = o.amount ?? 1
            let name = count > 1 ? "\(Int(min(count, 100))) pull-ups" : "First pull-up"
            return Outline(name: name, style: .gentle, legs: [
                .once("Hang for 10 seconds", "A doorframe bar is enough"),
                .often("Do 3 sets of rows", 12, 3, "Under a table or with a band", health: .strength),
                .often("Do 5 slow pull-ups down", 12, 3, "Jump up, take 5 seconds down", health: .strength),
                .often("Do 3 sets with a band", 12, 3, health: .strength),
            ] + (count > 1 ? [.often("Do 5 hard sets", 24, 3, health: .strength), .once("Do \(Int(min(count, 100))) pull-ups in a row")]
                           : [.once("Do a pull-up")]))
        },
        Trail("pushup", #"\b(push ?ups?|press ?ups?)\b"#) { o in
            let count = Int(min(o.amount ?? 50, 500))
            let every = o.wish.perWeek == 7
            return Outline(name: "\(count) push-ups", style: every ? .fills : .gentle, legs: [
                .once("Do your most push-ups", "Note the number, that's your start", health: .strength),
                .often("Do 3 sets of easy push-ups", 9, o.pace(3), "Knees or a countertop are fine", health: .strength),
                .often("Do 4 sets of push-ups", 12, o.pace(3), health: .strength),
                .often("Do 5 sets, add reps", 15, o.pace(3), health: .strength),
            ] + (every ? [] : [.once("Do \(count) push-ups in a row")]))
        },
        Trail("lift", #"\b(bench|squat|deadlift|dead lift|overhead press|ohp)(es|s|ing)?\b"#, veto: #"\b(park bench|work ?bench|warm the bench)\b"#) { o in
            let (lift, verb) = o.says("squat") ? ("Squat", "Squat") : o.says("dead ?lift") ? ("Deadlift", "Deadlift")
                : o.says("overhead|ohp") ? ("Press", "Press") : ("Bench", "Bench")
            let unit = o.unit == "kg" ? "kg" : "lb"
            guard let target = o.amount, target >= 20 else {
                return Outline(name: "Stronger \(lift.lowercased())", style: .fills, legs: [
                    .once("Film one easy set to check form"),
                    .often("\(verb) 3 sets of 8", 24, 2, "Add a little when all sets feel good", health: .strength),
                    .often("\(verb) 5 sets of 5", 24, 2, health: .strength),
                ])
            }
            let step = unit == "kg" ? 2.5 : 5.0
            let guess = (target * 0.75 / step).rounded() * step
            let start = o.startingAt.flatMap { $0 < target ? $0 : nil } ?? guess
            let sets = ["3 sets of 8", "4 sets of 6", "5 sets of 5", "5 sets of 3"]
            let gates = Camps.quarters(from: start, to: target, round: step)
            var legs: [Draft] = [.once("\(verb) an easy set of 5", "Use a spotter or safety bars", health: .strength)]
            for (i, gate) in gates.enumerated() {
                var leg = Draft.often("\(verb) \(sets[sets.count - gates.count + i])", 12, o.pace(2), i == 0 ? "Add weight when every rep is clean" : "", health: .strength)
                leg.gate = gate
                legs.append(leg)
            }
            return Outline(name: "\(lift) \(Int(min(target, 2_000)))", style: .ends, legs: legs,
                           number: .init(unit: unit, start: start, target: target), asksStart: true)
        },
        Trail("strength", #"\b(get(ting)? (strong(er)?|fit(ter)?|in (better )?shape|jacked|ripped)|lift(ing)? weights|strength train\w*|weight ?lifting|(go|going) to the gym|gym\b|work ?(ing )?out|exercise|calisthenics|be (more )?(fit|active|strong))\b|\bstronger\b"#,
              veto: #"\b(relationship|bond|marriage|brain|mind|faith|team|password|work out (how|what|why|where|who|the)|core values)\b"#) { o in
            Outline(name: o.says("gym") ? "The gym" : o.says("strong|lift|strength|jacked|weight") ? "Get strong" : "Get fit", style: .fills, legs: [
                .once("Do 10 squats, 10 push-ups", "That counts as a start", health: .strength),
                .often("Do 20 minutes of strength", 12, o.pace(3), "Squat, push, pull, carry", health: .strength),
                .often("Lift for 30 minutes", 24, o.pace(3), "Add a little when it feels easy", health: .strength),
                .often("Lift for 45 minutes", 48, o.pace(3), health: .strength),
            ])
        },
    ]
}
