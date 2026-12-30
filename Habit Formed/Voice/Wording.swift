import Foundation

/// A change in plain words.
nonisolated enum Wording {
    static func fill(_ change: inout Receipt.Change, leg legID: UUID?, from before: Climb, to after: Climb) {
        change.left = left(after)
        if let number = after.number, abs(after.numberNow - before.numberNow) > 0.000_1 {
            change.label = label(after, number)
            change.from = number.text(before.numberNow, unit: number.isMoney)
            change.to = number.text(after.numberNow, unit: number.isMoney)
            return
        }
        if let leg = after.legs.first(where: { $0.id == legID }) {
            change.label = leg.title + ","
            change.from = "\(before.done(leg))"
            change.to = "\(after.done(leg))" + (leg.gate == nil && !leg.isOnce ? " of \(leg.times)" : "")
            if leg.isOnce { (change.from, change.to) = ("not done", "done") }
            return
        }
        // A number said again, unchanged.
        change.label = after.number.map { label(after, $0) } ?? after.name
        change.from = after.number?.text(before.numberNow, unit: false) ?? ""
        change.to = after.number?.text(after.numberNow, unit: false) ?? ""
    }

    private static func label(_ climb: Climb, _ number: Climb.Number) -> String {
        if number.isMoney { return number.goesDown ? "Owed" : "Saved" }
        if ["lb", "kg"].contains(number.unit) {
            return Lexicon.tags(of: Words.of(climb.title)).contains("gym") ? climb.name : "Weigh in"
        }
        if number.unit == "%" || number.unit.isEmpty { return climb.name }
        return number.unit.prefix(1).uppercased() + number.unit.dropFirst()
    }

    static func left(_ climb: Climb) -> String {
        if climb.isSummited { return "\(climb.name) is done" }
        if let number = climb.number {
            let togo = number.goesDown ? climb.numberNow - number.target : number.target - climb.numberNow
            if togo <= 0 { return "\(climb.name) reached" }
            return number.isMoney || number.unit == "%" ? "\(number.text(togo)) to go" : "\(number.text(togo)) left"
        }
        let togo = climb.stepsPlanned - climb.stepsTaken
        return togo == 1 ? "1 step left" : "\(togo) steps left"
    }
}
