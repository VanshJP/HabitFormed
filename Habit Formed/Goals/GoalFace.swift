import Foundation

/// A goal as the goals page shows it: where it stands in a few words, and the one
/// thing that can be done about it there.
nonisolated struct GoalFace: Identifiable, Equatable {
    enum Shelf { case progress, once, health }

    enum Act: Equatable {
        /// One more of them.
        case add(Climb.Leg)
        /// Done today, or not.
        case today(Climb.Leg, isDone: Bool)
        /// Done, or still to do.
        case once(Climb.Leg)
        /// Its number, which only the person knows.
        case number
        /// Apple Health keeps it, or nothing is left of it.
        case none
    }

    let id: UUID
    let title: String
    let shelf: Shelf
    /// "185 of 225 lb", "3 of 30 days".
    let line: String
    /// The same in two, for a reading: "43.6" and "goal 50".
    let now: String
    let aim: String
    /// How far it has come, 0 to 1.
    let share: Double
    let act: Act
    let isDone: Bool

    init(_ climb: Climb, on day: Date = .now) {
        id = climb.id
        isDone = climb.isSummited
        let leg = climb.currentLeg, isOnce = climb.number == nil && climb.legs.count == 1 && climb.legs[0].isOnce
        // What never ends comes as far as its week does.
        share = leg.map { $0.goesOn && climb.number == nil && climb.legs.count == 1 ? min(Double(climb.week(of: day).done) / Double($0.perWeek), 1) : climb.altitude } ?? climb.altitude
        shelf = isOnce ? .once : climb.health?.isByItself == true ? .health : .progress
        title = isOnce ? climb.title : Self.startsWithFigure(climb.name) && climb.number != nil ? climb.numberName : climb.name
        act = switch leg {
        case _ where shelf == .health: .none
        case let leg? where isOnce: .once(leg)
        case nil where isOnce: .once(climb.legs[0])
        case _ where climb.isGivenByHand && !climb.isSummited: .number
        case let leg? where leg.perWeek == 7 && leg.adds == 0:
            .today(leg, isDone: climb.steps.contains { $0.legID == leg.id && Calendar.current.isDate($0.day, inSameDayAs: day) })
        case let leg?: .add(leg)
        case nil: .none
        }
        if let number = climb.number {
            now = climb.isUnsaid ? "" : Self.short(climb.numberNow, number)
            aim = "goal \(Self.short(number.target, number))"
        } else {
            (now, aim) = ("", "")
        }
        line = Self.line(climb, title: title, isOnce: isOnce, on: day)
    }

    /// "20 books" over "1 of 20" says it twice, so the tile is called Books.
    private static func startsWithFigure(_ name: String) -> Bool { name.first.map { $0.isNumber || $0.isCurrencySymbol } ?? false }

    private static func line(_ climb: Climb, title: String, isOnce: Bool, on day: Date) -> String {
        if climb.isSummited { return climb.standing(short: true) }
        if isOnce { return climb.isUndated ? "" : Self.day(climb.summitOn, from: day) }
        if let number = climb.number {
            if climb.isUnsaid { return "Goal \(number.text(number.target))" }
            // How far it has come is counted from where it began, so that is not "185 of 225".
            if number.goesDown || number.start != 0 { return "\(number.text(climb.numberNow)), goal \(number.text(number.target, unit: number.isOfItself || !number.goesDown))" }
            let isNamed = title.caseInsensitiveCompare(number.unit) == .orderedSame
            return "\(number.text(climb.numberNow, unit: number.isMoney)) of \(number.text(number.target, unit: !isNamed))"
        }
        guard climb.legs.count == 1, let leg = climb.legs.first, !leg.goesOn else { return climb.line(on: day) ?? climb.standing() }
        return "\(climb.done(leg)) of \(leg.times)\(leg.title.hasPrefix(Climb.without) ? " days" : "")"
    }

    /// "Dec 31", with its year when that is not this one.
    private static func day(_ date: Date, from today: Date) -> String {
        let isThisYear = Calendar.current.isDate(date, equalTo: today, toGranularity: .year)
        return date.formatted(isThisYear ? .dateTime.month(.abbreviated).day() : .dateTime.month(.abbreviated).day().year())
    }

    /// Steps of a year are read in thousands and millions.
    private static func short(_ value: Double, _ number: Climb.Number) -> String {
        number.unit == "steps" ? value.formatted(.number.notation(.compactName).precision(.fractionLength(0...1)))
            : number.text(value, unit: false) + (number.isAverage ? " h" : "")
    }
}

private extension Character {
    nonisolated var isCurrencySymbol: Bool { "$€£".contains(self) }
}
