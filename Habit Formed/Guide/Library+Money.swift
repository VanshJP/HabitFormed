import Foundation

nonisolated extension Guide {
    static let moneyTrails: [Trail] = [
        Trail("debt", #"\b(pay(ing)? (off|down)|clear|get (out of|rid of)|kill)\b.{0,30}\b(debt|loans?|credit cards?|mortgage|car)\b|\bdebt free\b|\bpay off\b.{0,6}[$€£]"#) { o in
            savings(o, name: "Debt free", first: .once("List debts and rates", "Pay extra on the highest rate first"),
                    move: { "Put \($0) toward the debt" }, plain: "Pay extra toward the debt")
        },
        Trail("house", #"\b(buy|save for|saving for|afford|get)\b.{0,20}\b(house|home|condo|apartment of my own|down ?payment|flat)\b|\bdown ?payment\b|\bhouse deposit\b|\bfirst home\b"#,
              veto: #"\b(clean|gym|office|decorat\w*|warming)\b"#) { o in
            savings(o, name: "A house", first: .once("Open a house account", "Keep it apart from spending money"),
                    move: { "Save \($0) for the house" }, plain: "Save for the house")
        },
        Trail("save", #"\b(save|saving|savings|emergency fund|rainy day fund|set aside|put away|stash)\b.{0,30}(\d|money|cash|fund|up|more)|\b(save money|save up|emergency fund|savings)\b|[$€£] ?[\d,]+ ?k? (saved|in savings)"#,
              veto: #"\b(whales?|planet|world|earth|lives?|marriage|relationship|time|energy|water|revenue|mrr|sales)\b"#) { o in
            savings(o, name: o.amount.map { money(o, monthly(o, $0)) } ?? "Savings", first: .once("Open a savings account", "Somewhere you won't dip into"),
                    move: { "Move \($0) to savings" }, plain: "Move money to savings")
        },
    ]

    private static func money(_ o: Order, _ value: Double) -> String {
        Climb.Number(unit: o.unit.isEmpty || !["$", "€", "£"].contains(o.unit) ? "$" : o.unit, start: 0, target: value).text(value)
    }

    /// A weekly amount that fills the time, or a habit when no sum was said.
    private static func savings(_ o: Order, name: String, first: Draft, move: (String) -> String, plain: String) -> Outline {
        guard let target = o.amount.map({ monthly(o, $0) }), target >= 20 else {
            return Outline(name: name, style: .fills, legs: [first, .often(plain, 26, 1, "Set it to happen on payday")])
        }
        let start = Camps.start(o.startingAt, toward: target)
        let weeks = max(1, Int(o.weeks - Climb.Leg(title: "").weeks))
        let amount = Camps.natural((target - start) / Double(weeks))
        let unit = ["$", "€", "£"].contains(o.unit) ? o.unit : "$"
        let number = Climb.Number(unit: unit, start: start, target: target)
        var leg = Draft.often(move(number.text(amount)), max(1, Int(((target - start) / amount).rounded(.up))), 1, "Set it to happen on payday")
        leg.gate = target
        leg.adds = amount
        leg.isSized = true
        return Outline(name: name, style: .fills, legs: [first, leg], number: number)
    }
}
