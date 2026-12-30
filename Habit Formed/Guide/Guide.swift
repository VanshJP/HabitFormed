import Foundation

/// Turns what someone typed into a plan, all on the device.
nonisolated enum Guide {
    /// The plan known by heart, at once. Nil when nothing in the library fits.
    static func known(_ text: String, from start: Date = .now, startingAt number: Double? = nil) -> Plan? {
        let wish = read(text, from: start)
        return trail(for: wish).map { plan($0, for: wish, from: start, startingAt: number) }
    }

    /// A plan for anything. Never fails, and never takes longer than a few
    /// seconds.
    static func plan(_ text: String, from start: Date = .now, startingAt number: Double? = nil) async -> Plan {
        if let plan = known(text, from: start, startingAt: number) { return plan }
        let wish = read(text, from: start)
        // Asked how to stop something, the model invents chores: the plain
        // trail is better at it.
        let modelled = isWithout(wish.words) ? nil : await written(for: wish)
        let written = modelled ?? plainDrafts(for: wish)
        let days = Calendar.current.days(from: start, to: wish.summitOn)
        var outline = counting(written, toward: wish, startingAt: number)
        outline.legs = outline.legs.map { leg in
            var leg = leg
            if leg.perWeek > 0, let pace = wish.perWeek { (leg.times, leg.perWeek) = (leg.times * pace / leg.perWeek, pace) }
            return leg
        }
        return Plan(title: wish.title.isEmpty ? "My goal" : wish.title, name: outline.name, summitOn: wish.summitOn,
                    number: outline.number, asksStart: outline.asksStart,
                    legs: legs(outline.legs, days: days, style: outline.style), outline: outline)
    }

    /// Gives a goal with a number its camps, a share for each repeated leg.
    private static func counting(_ outline: Outline, toward wish: Wish, startingAt said: Double?) -> Outline {
        guard let amount = wish.amount, isStanding(amount.unit) else { return outline }
        var outline = outline
        let isDown = wish.from.map { $0 > amount.value } ?? Pattern(#"^(lower|reduce|decrease|bring down|cut)\b|\bdown to\b"#).matches(wish.words)
        let known = said ?? wish.from
        let start = isDown ? known.flatMap { $0 > amount.value ? $0 : nil } ?? (amount.value * 1.2).rounded(.up)
            : Camps.start(known, toward: amount.value)
        let paced = outline.legs.indices.filter { outline.legs[$0].perWeek > 0 }
        guard !paced.isEmpty else { return outline }
        // Nothing comes after the last camp: reaching the number is the top.
        outline.legs = Array(outline.legs[...paced[paced.count - 1]])
        for (order, i) in paced.enumerated() {
            let gate = start + (amount.value - start) * Double(order + 1) / Double(paced.count)
            outline.legs[i].gate = order == paced.count - 1 ? amount.value : gate.rounded()
        }
        outline.number = .init(unit: amount.unit, start: start, target: amount.value)
        outline.asksStart = isDown && wish.from == nil
        return outline
    }

    /// The same goal with its trail sized for another day. `keepsLegs` when
    /// the person has corrected them, so none comes back and none is dropped.
    static func fit(_ plan: Plan, to summitOn: Date, from start: Date, keepsLegs: Bool = false) -> Plan {
        let days = Calendar.current.days(from: start, to: summitOn)
        var fitted = plan
        fitted.summitOn = summitOn
        if keepsLegs {
            fitted.legs = resized(plan.legs, days: days, style: plan.outline?.style ?? .ends)
            return fitted
        }

        // A library trail is built again, so legs a short time dropped come
        // back and amounts like "Move $100" are worked out afresh.
        var wish = read(plan.title, from: start)
        wish.summitOn = summitOn
        if let trail = trail(for: wish) {
            var again = self.plan(trail, for: wish, from: start, startingAt: plan.number?.start)
            (again.title, again.name) = (plan.title, plan.name)
            return again
        }
        if let outline = plan.outline { fitted.legs = legs(outline.legs, days: days, style: outline.style) }
        return fitted
    }
}
