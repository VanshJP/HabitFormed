import Foundation

/// A goal with a number: whether it was given, moved, or only worked toward.
nonisolated extension HeardParser {
    private static let standing = Pattern(#"\b(im at|i am at|at|have|has|hit|now|reached|up to|down to|total|balance|passed|crossed|thats|makes|so far|owe|is|im on|on)\s+(about |around )?\$?\d"#)
    private static let fell = Pattern(#"\b(lost|dropped|down|shed)\b(?!.*\b(to|at)\b)"#)
    private static let rose = Pattern(#"\b(gained|up|added|put on)\b(?!.*\b(to|at)\b)"#)
    private static let added = Pattern(#"\b(new|more|another|got|gained|added|signed up)\b"#)
    private static let finished = Pattern(#"\b(finish\w*|read|done|did|completed?|knocked out|got through)\b"#)
    private static let unfinished = Pattern(#"\b(start\w*|began|begin\w*|reading (a|an|another|my|the)|bought|buying|ordered|picked up)\b"#)

    private func digits(_ clause: Clause) -> String { clause.words.map { $0.isMoney ? "$" + $0.text : $0.text }.joined(separator: " ") }

    private func changed(_ goal: Profile, _ delta: Double, _ clause: Clause, _ day: Date) -> Placed {
        .found([reading(max(0, goal.climb.numberNow + delta), goal, clause, day, change: delta)])
    }

    /// Body weight, body fat, a lift: only ever given.
    func measured(_ goal: Profile, _ clause: Clause, _ day: Date) -> Placed {
        guard let number = goal.climb.number else { return step(goal, clause, day) }
        let unit = number.unit
        let said = digits(clause)
        if let value = Amounts(clause, unit: unit).value(for: unit) {
            let small = value < goal.climb.numberNow * 0.3
            if small, Self.fell.matches(said) { return changed(goal, -value, clause, day) }
            if small, Self.rose.matches(said) { return changed(goal, value, clause, day) }
            let marks = [goal.climb.numberNow, number.target].filter { $0 > 0 }
            let isNear = value >= (marks.min() ?? 0) * 0.6 && value <= (marks.max() ?? .infinity) * 1.5
            return isNear ? .found([reading(value, goal, clause, day)]) : .lost
        }
        // "walked for half an hour" toward a weight is a step; "weighed myself"
        // and "stepped on the scale" are not.
        let tags = Lexicon.tags(of: clause.words)
        if tags == ["weigh"] || Pattern(#"\bon the scale\b"#).matches(said), !(goal.climb.currentLeg?.isOnce ?? false) { return .nothing }
        return step(goal, clause, day)
    }

    func money(_ goal: Profile, _ clause: Clause, _ day: Date) -> Placed {
        guard let number = goal.climb.number, let value = Amounts(clause, unit: "$").value(for: "$") else { return step(goal, clause, day) }
        let said = digits(clause)
        // "Pulled 300 out, so it's down to 900."
        if let at = Pattern(#"\b(down to|now at|left with|balance is|total is)\s+\$?(\d+(\.\d+)?)"#).first(in: said), let total = Double(at[2]) {
            return .found([reading(total, goal, clause, day)])
        }
        if Pattern(#"\b(took|pulled|withdrew|spent|(dipped|dug) into)\b"#).matches(said) { return step(goal, clause, day, amount: number.goesDown ? value : -value) }
        let moved = Pattern(#"\b(saved|moved|put|added|paid|deposit\w*|transfer\w*|invested|stashed|sent)\b"#).matches(said)
        if Self.standing.matches(said), !moved { return .found([reading(value, goal, clause, day)]) }
        return step(goal, clause, day, amount: number.goesDown ? -value : value)
    }

    func tally(_ goal: Profile, _ clause: Clause, _ day: Date) -> Placed {
        let unit = goal.climb.number?.unit ?? ""
        let said = digits(clause)
        var value = Amounts(clause, unit: unit).value(for: unit)
        if ["videos", "posts", "episodes"].contains(unit) {
            let shared = Pattern(#"\b(posted|uploaded|published|released|(is|are|went) (live|up|out))\b"#).matches(said)
            if !shared, Pattern(#"\b(shot|filmed|recorded|edited|editing|filming|recording|working on)\b"#).matches(said) { return .nothing }
            // Posting in a forum is not posting a video.
            if shared, value == nil {
                guard Pattern(#"\b"# + unit.dropLast() + #"\b"#).matches(said) else { return .lost }
                value = 1
            }
        }
        // "That's book number fourteen done."
        if let nth = Pattern(#"\b"# + unit.dropLast() + #" (number )?(\d+)\b"#).first(in: said), !unit.isEmpty, let total = Double(nth[2]) {
            return .found([reading(total, goal, clause, day)])
        }
        if unit == "books" {
            if Self.unfinished.matches(said) { return .nothing }
            // "read a book" and "finished two books", not "read for 20 minutes".
            if let count = Pattern(#"(?:\b(a|an|another|one)|(\d+))( more| whole| new| good)? books?\b"#).first(in: said), Self.finished.matches(said) {
                value = Double(count[2]) ?? 1
            } else if Pattern(#"\bfinish\w* (my|the|that|this) (\w+ )?(book|novel)\b"#).matches(said) {
                value = 1
            } else if !Self.standing.matches(said) {
                value = nil
            }
        } else if value == nil, ["posts", "videos", "episodes", "songs", "recipes", "drawings", "paintings"].contains(unit),
                  Pattern(#"\b(a|an|another)( \w+)? (post|video|episode|song|recipe|drawing|painting)\b"#).matches(said) {
            value = 1
        }
        guard let value else {
            // On a leg that is itself "Finish a book", reading is not finishing one.
            let adds = Legs.choose(goal.climb, clause)?.adds ?? 0
            if unit == "books", adds != 0, !(Self.finished.matches(said) && said.contains("finish")) { return .nothing }
            return step(goal, clause, day)
        }
        // "That's one more down" is one more, not a total of one.
        let isMore = Pattern(#"\b\d+ more\b"#).matches(said)
        if Self.standing.matches(said), !isMore { return .found([reading(value, goal, clause, day)]) }
        return step(goal, clause, day, amount: value)
    }

    func audience(_ goal: Profile, _ clause: Clause, _ day: Date) -> Placed {
        let unit = goal.climb.number?.unit ?? ""
        let said = digits(clause)
        var value = Amounts(clause, unit: unit).value(for: unit)
        let one = String(unit.dropLast())
        if value == nil, Pattern(#"\b(a|an|another|my first)( new)? "# + one + #"\b"#).matches(said), Self.added.matches(said) { value = 1 }
        // "Shipped one thing users asked for" is its step, not one more user.
        guard let value, !goal.climb.legs.contains(where: { Legs.isSaid($0, clause) }) else { return step(goal, clause, day) }
        if Pattern(#"\blost\b"#).matches(said) { return changed(goal, -value, clause, day) }
        if Self.standing.matches(said) { return .found([reading(value, goal, clause, day)]) }
        if Self.added.matches(said) && value < max(goal.climb.numberNow, 50) || value < goal.climb.numberNow * 0.8 {
            return changed(goal, value, clause, day)
        }
        return .found([reading(value, goal, clause, day)])
    }
}
