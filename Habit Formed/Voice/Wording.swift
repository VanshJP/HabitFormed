import Foundation

/// A change in plain words.
nonisolated enum Wording {
    static func fill(_ change: inout Receipt.Change, leg legID: UUID?, from before: Climb, to after: Climb) {
        change.left = left(after, on: change.day ?? .now)
        change.step = after.legs.first { $0.id == legID }?.title
        if let number = after.number, abs(after.numberNow - before.numberNow) > 0.000_1 {
            change.label = after.numberName
            change.from = number.text(before.numberNow, unit: number.isOfItself)
            change.to = number.text(after.numberNow, unit: number.isOfItself)
            return
        }
        if let leg = after.legs.first(where: { $0.id == legID }) {
            change.label = leg.title + ","
            change.from = "\(before.done(leg))"
            change.to = "\(after.done(leg))" + (leg.gate == nil && !leg.isOnce && !leg.goesOn ? " of \(leg.times)" : "")
            if leg.goesOn, let week = after.line(on: change.day ?? .now) {
                (change.from, change.to) = ("\(before.week(of: change.day ?? .now).done)", week)
            }
            if leg.isOnce { (change.from, change.to) = ("not done", "done") }
            return
        }
        // A number said again, unchanged.
        change.label = after.number == nil ? after.name : after.numberName
        change.from = after.number?.text(before.numberNow, unit: after.number?.isOfItself == true) ?? ""
        change.to = after.number?.text(after.numberNow, unit: after.number?.isOfItself == true) ?? ""
    }

    static func left(_ climb: Climb, on day: Date = .now) -> String {
        if climb.isSummited { return "\(climb.name) is done" }
        // What goes on has nothing left, only a week.
        if climb.currentLeg?.goesOn == true { return climb.line(on: day)?.firstUppercased ?? "" }
        if let number = climb.number {
            if number.isAverage { return climb.standing() }
            let togo = number.goesDown ? climb.numberNow - number.target : number.target - climb.numberNow
            if togo <= 0 { return "\(climb.name) reached" }
            return number.isOfItself ? "\(number.text(togo)) to go" : "\(number.text(togo)) left"
        }
        let togo = climb.stepsPlanned - climb.stepsTaken
        let step = climb.currentLeg?.title.hasPrefix(Climb.without) == true ? "day" : "step"
        return "\(togo) \(step)\(togo == 1 ? "" : "s") left"
    }
}
