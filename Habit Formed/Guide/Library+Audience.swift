import Foundation

nonisolated extension Guide {
    static let audienceTrails: [Trail] = [
        Trail("revenue", #"\b(mrr|arr|revenue|in sales|monthly recurring)\b|\b(make|earn|hit|reach|get to|bring in)\b.{0,6}[$€£] ?\d|[$€£] ?[\d,.]+ ?[km]? (a|per|each) (month|year)"#,
              veto: #"\b(save|savings|debt|loan|invest|raise|salary|donat\w*|fundrais\w*)\b"#) { o in
            let target = o.amount ?? 1_000
            let unit = ["€", "£"].contains(o.unit) ? o.unit : "$"
            let actions = ["Ask someone to pay", "Ask someone to pay", "Offer it to someone new", "Follow up with 3 leads",
                           "Improve the offer", "Double down on what sells"]
            return ladder(o, unit: unit, target: target, name: "\(Climb.Number(unit: unit, start: 0, target: target).text(target))\(o.says("mrr|month") ? " a month" : "")",
                          first: .once("Write who would pay"), actions: actions)
        },
        Trail("followers", #"\b(followers?|subscribers?|subs)\b|\bgrow (my )?(instagram|tiktok|youtube|twitter|audience|channel|newsletter|following)\b"#) { o in
            let unit = o.unit == "subscribers" || o.says("subscri|youtube|newsletter") ? "subscribers" : "followers"
            let actions = ["Invite 3 people you know", "Post something useful", "Reply to bigger accounts",
                           "Post your best format", "Team up with another creator", "Publish on a fixed day"]
            return counted(o, unit: unit, first: .once("Write who it is for"), actions: actions, otherwise: 1_000)
        },
        Trail("customers", #"\b(customers?|clients?|paying users)\b|\b\d[\d,.]* ?[km]? (paying )?sales\b"#,
              veto: #"\b(customer service|client work)\b"#) { o in
            let actions = ["Ask one person to buy it", "Message 5 likely buyers", "Ask a buyer for referrals",
                           "Repeat what sold", "Try a new way to sell", "Improve why they return"]
            return counted(o, unit: o.says("client") ? "clients" : "customers", first: .once("List 10 likely buyers"), actions: actions, otherwise: 100)
        },
        Trail("users", #"\b(users?|downloads|sign ?ups|members|installs|active users)\b|\b\d[\d,.]* ?[km] (people )?(using|on) (my|the)\b"#,
              veto: #"\b(followers?|drugs?)\b"#) { o in
            let unit = o.says("download|install") ? "downloads" : o.says("sign ?up") ? "signups" : o.says("member") ? "members" : "users"
            let actions = ["Ask one person to try it", "Post where your users are", "Ship what a user wants",
                           "Tell one story about it", "Do more of what works", "Ask users to invite one"]
            return counted(o, unit: unit, first: .once("Write down who it is for"), actions: actions, otherwise: 1_000)
        },
    ]

    private static func counted(_ o: Order, unit: String, first: Draft, actions: [String], otherwise: Double) -> Outline {
        let target = o.amount ?? otherwise
        let number = Climb.Number(unit: unit, start: 0, target: target)
        return ladder(o, unit: unit, target: target, name: number.text(target), first: first, actions: actions)
    }

    /// Camps at ten, a hundred, a thousand: each is won a different way.
    private static func ladder(_ o: Order, unit: String, target: Double, name: String, first: Draft, actions: [String]) -> Outline {
        let start = Camps.start(o.startingAt, toward: target)
        let paces = [(10, 5), (24, 3), (30, 2), (30, 3), (30, 2), (30, 2)]
        var legs = start == 0 ? [first] : []
        for gate in Camps.tens(from: start, to: target) {
            let band = Camps.band(gate)
            // A goal between two camps carries on with the same action.
            if legs.last?.title == actions[band] {
                legs[legs.count - 1].gate = gate
                continue
            }
            var leg = Draft.often(actions[band], paces[band].0, paces[band].1)
            leg.gate = gate
            legs.append(leg)
        }
        return Outline(name: name, style: .fills, legs: legs, number: .init(unit: unit, start: start, target: target))
    }
}
