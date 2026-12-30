import Foundation

nonisolated extension Guide {
    static let bodyTrails: [Trail] = [
        Trail("bodyfat", #"\bbody ?fat\b|\b\d+ ?% ?bf\b|\b((six|6) ?pack|visible abs|get abs|lean out|get lean|get shredded)\b"#) { o in
            let target = o.unit == "%" ? o.amount.map { min(max($0, 3), 60) } : nil
            guard let target else {
                return Outline(name: o.says("abs|pack") ? "Six pack" : "Get lean", style: .fills, legs: bodyLegs(o, first: .once("Walk for 10 minutes", health: .walk)))
            }
            let start = o.startingAt.flatMap { $0 >= target + 1 && $0 < 75 ? $0 : nil } ?? target + 7
            return weighed(o, unit: "%", start: start, target: target, name: "\(Int(target))% body fat",
                           legs: bodyLegs(o, first: nil))
        },
        Trail("gain", #"\b(gain|bulk|put on|add)\b.{0,16}\b(weight|muscle|mass|pounds|lbs?|kg|size)\b|\b(bulk up|build muscle|put on size|bulking)\b"#) { o in
            let unit = o.unit == "kg" ? "kg" : "lb"
            let legs = gainLegs(o)
            guard let amount = o.amount, o.unit != "%" else {
                return Outline(name: "Build muscle", style: .fills, legs: [.once("Do 10 squats, 10 push-ups", health: .strength)] + legs)
            }
            let isDelta = amount < 80
            let start = o.startingAt.flatMap { isBody($0, unit) && (isDelta || $0 <= amount - 1) ? $0 : nil } ?? (isDelta ? (unit == "kg" ? 65 : 150) : amount - (unit == "kg" ? 6 : 15))
            let target = isDelta ? start + amount : amount
            return weighed(o, unit: unit, start: start, target: target, name: isDelta ? "Gain \(Int(amount)) \(unit)" : "\(Int(amount)) \(unit)",
                           legs: legs)
        },
        Trail("weight", #"\b(lose|drop|shed|cut)\b.{0,16}\b(weight|fat|pounds|lbs?|kg|kilos)\b|\b(lose|drop|shed) \d+\b|\b(weigh|get (down )?to|down to|cut to|back to)\b.{0,6}\b\d{2,3}( ?(lb|lbs|pounds|kg|kilos))?$|\b\d{2,3} ?(lb|lbs|pounds|kg|kilos)\b|\b(weight loss|lose it|slim down|drop a size)\b|\b(track|log|record|check|watch|know|manage)(ing)? (my )?(body ?)?weight\b|\bweigh (myself|in)\b"#,
              veto: #"\b(pack|save|users?|followers?|miles|dumbbells?|kettlebell|curl|press|carry|sleep|lose my)\b"#) { o in
            let unit = o.unit == "kg" || o.says("\\bkgs?\\b|kilo") ? "kg" : "lb"
            guard let amount = o.amount, amount >= 2, amount < 700 else {
                // No number said: a twentieth off is a start, and is easily changed.
                let start = o.startingAt.flatMap { isBody($0, unit) ? $0 : nil } ?? (unit == "kg" ? 85 : 190)
                return weighed(o, unit: unit, start: start, target: (start * 0.95).rounded(), name: o.says("lose|loss|slim|drop") ? "Lose weight" : "Weight",
                               legs: bodyLegs(o, first: nil))
            }
            // "Lose 20" is how much, "get to 170" is where.
            let isDelta = !o.says("\\b(weigh|to|at|be)\\b") && (amount < 80 || o.says("\\b(lose|drop|shed)\\b"))
            let usual: Double = unit == "kg" ? 85 : 190
            let start = o.startingAt.flatMap { isBody($0, unit) && (isDelta ? $0 > amount + 30 : abs($0 - amount) >= 1) ? $0 : nil }
                ?? (isDelta ? max(usual - 10, amount + 100) : amount + (unit == "kg" ? 9 : 20))
            let target = isDelta ? start - amount : amount
            if target > start {
                return weighed(o, unit: unit, start: start, target: target, name: "\(Int(amount)) \(unit)",
                               legs: gainLegs(o))
            }
            return weighed(o, unit: unit, start: start, target: target, name: isDelta ? "Lose \(Int(amount)) \(unit)" : "\(Int(amount)) \(unit)",
                           legs: bodyLegs(o, first: nil))
        },
        Trail("sleep", #"\b(sleep(ing)?|bed ?time|go(ing)? to bed|in bed by|wake up (early|earlier|at)|get up (early|earlier|at)|early riser|insomnia)\b"#,
              veto: #"\b(train(ing)? (my|the) (dog|baby|puppy)|sleeping bag)\b"#) { o in
            let wake = o.says("wake|get up|early riser")
            return Outline(name: wake ? "Early riser" : "Sleep", style: .fills, legs: [
                .once(wake ? "Set an alarm across room" : "Set a wind down alarm", "An hour before you want to be asleep"),
                .often("Charge phone in kitchen", 14, 7, "Make the room dark and cool"),
                .often(wake ? "Get up at your alarm" : "Be in bed on time", 60, 7, "Same wake time on weekends helps most"),
                .often("Get morning sunlight", 60, 5, "Morning light sets your clock"),
            ])
        },
        Trail("water", #"\b(drink(ing)? (more |enough )?water|hydrat\w*|stay hydrated)\b"#) { o in
            Outline(name: "More water", style: .fills, legs: [
                .once("Fill and finish a bottle"),
                .often("Drink water on waking", 30, o.pace(7), "Put the glass out the night before"),
                .often("Finish a bottle by noon", 60, o.pace(7), "Keep it where you can see it"),
            ])
        },
        Trail("steps", #"\b(steps|walk(ing)? (more|daily|every ?day)|daily walks?|go for (a )?walks?|walk \d+ (times|x|days|minutes))\b"#) { o in
            let steps = o.unit == "steps" || (o.amount ?? 0) >= 3_000 ? min(o.amount ?? 8_000, 30_000) : nil
            let goal = steps.map { $0.formatted(.number.precision(.fractionLength(0))) }
            return Outline(name: goal.map { "\($0) steps" } ?? "Daily walk", style: .fills, legs: [
                .once("Walk for 10 minutes", health: .walk),
                .often("Walk for 20 minutes", 14, o.pace(7), "After a meal is an easy time", health: .walk),
                .often(goal.map { "Walk until you pass \($0)" } ?? "Walk for 30 minutes", 90, o.pace(7), goal == nil ? "" : "Park further, take the stairs", health: .walk),
            ])
        },
    ]

    private static func isBody(_ weight: Double, _ unit: String) -> Bool {
        unit == "kg" ? (30...320).contains(weight) : (70...700).contains(weight)
    }

    private static func gainLegs(_ o: Order) -> [Draft] {
        [
            .often("Lift for 45 minutes", 24, o.pace(3), "Add a little when it feels easy", health: .strength),
            .often("Cook a big dinner at home", 24, 4, "Make enough for tomorrow's lunch"),
            .often("Be in bed by 11", 30, 7, "Muscle is built while you sleep"),
            .often("Lift for an hour", 36, o.pace(4), health: .strength),
        ]
    }

    /// Movement, meals at home and sleep. No diets, no counting.
    private static func bodyLegs(_ o: Order, first: Draft?) -> [Draft] {
        (first.map { [$0] } ?? []) + [
            .often("Walk for 30 minutes", 20, o.pace(5), "After dinner is an easy time", health: .walk),
            .often("Cook dinner at home", 24, 4, "Start with half a plate of vegetables"),
            .often("Lift for 30 minutes", 24, 3, "Muscle is worth keeping", health: .strength),
            .often("Be in bed by 11", 30, 7, "Short sleep makes you hungrier"),
        ]
    }

    /// Camps a quarter of the way apart on a number that is weighed. Weighing
    /// in is no step of it: the scale is always there.
    private static func weighed(_ o: Order, unit: String, start: Double, target: Double, name: String, legs: [Draft]) -> Outline {
        let gates = Camps.quarters(from: start, to: target, round: 1)
        let camps = zip(gates, legs).map { gate, leg in
            var leg = leg
            leg.gate = gate
            return leg
        }
        return Outline(name: name, style: .ends, legs: camps, number: .init(unit: unit, start: start, target: target), asksStart: true)
    }
}
