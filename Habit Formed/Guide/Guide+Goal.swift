import Foundation

/// What someone typed, as a goal and nothing more: a number to reach, or one
/// thing to do. No step is made up for it, and the words on its key are theirs.
nonisolated extension Guide {
    /// `perWeek` and `day` are what was picked over what the words say.
    static func goal(_ text: String, from start: Date = .now, startingAt now: Double? = nil, perWeek picked: Int? = nil, by day: Date? = nil) -> Plan? {
        var wish = read(text, from: start)
        guard wish.words.contains(where: \.isLetter) || wish.amount != nil else { return nil }
        if let day { (wish.summitOn, wish.saidDay) = (day, true) }
        // The library knows what number is meant, and how often a thing is usually done.
        let known = trail(for: wish).map { plan($0, for: wish, from: start, startingAt: now) }
        var goal = Plan(title: wish.title, name: known?.name ?? shortName(wish.title), summitOn: wish.summitOn, saysDay: wish.saidDay, legs: [])

        if let number = known?.number, known?.asksStart == true { return measured(number, asks: true, goal) }
        if let said = weekly(in: wish.title) { return done(said.title, picked ?? said.perWeek, says: true, wish, start, goal) }
        // Books and videos: each one is pressed.
        if picked == nil, let number = known?.number, let leg = known?.legs.last(where: { $0.gate != nil }), leg.adds == 1,
           wish.perWeek == nil || number.target > 7, !climbing.matches(wish.words) {
            goal.number = number
            goal.legs = [leg]
            return goal
        }
        if let pace = wish.perWeek { return done(withoutPace(wish.title), picked ?? pace, says: true, wish, start, goal) }
        if picked == nil, let number = known?.number ?? plainNumber(wish, from: now) { return measured(number, asks: false, goal) }
        return done(wish.title, picked ?? usual(known, wish), says: picked != nil, wish, start, goal)
    }

    /// Anyone can say where it stands but the app: it is given by hand.
    private static func measured(_ number: Climb.Number, asks: Bool, _ goal: Plan) -> Plan {
        var goal = goal
        (goal.number, goal.asksStart) = (number, asks)
        return goal
    }

    private static func done(_ title: String, _ perWeek: Int, says: Bool, _ wish: Wish, _ start: Date, _ goal: Plan) -> Plan {
        var goal = goal, title = title
        let kept = perWeek > 0 ? without(wish) : nil
        // How often is said beside it, so its name does not say it again.
        if perWeek > 0, kept == nil { goal.title = title }
        title = kept ?? title
        // It ends only when a last day was given. Otherwise it goes on.
        let weeks = Double(max(Calendar.current.days(from: start, to: wish.summitOn), 1)) / 7
        let times = perWeek == 0 ? 1 : wish.saidDay ? max(Int((weeks * Double(perWeek)).rounded()), 1) : 0
        goal.legs = [.init(title: title, times: times, perWeek: perWeek,
                           health: perWeek == 0 ? nil : Lexicon.health(in: title))]
        goal.saysPace = says
        if perWeek > 0 { goal.name = title }
        return goal
    }

    // MARK: - How often

    private static let count = #"(\d+|a|an|one|two|three|four|five|six|seven|eight|nine|ten|twelve|fifteen|twenty)"#
    private static let things = Pattern(#"^(.*?)\b\#(count) ((?:[a-z]+ ){0,2}?[a-z]+) (?:a|per|each|every) (?:week|wk)\b(.*)$"#)
    private static let sittings: Set<String> = ["times", "time", "once", "twice", "thrice", "x", "days", "day", "nights", "night", "mornings", "evenings"]
    /// Measured out, so it is one sitting and not so many of them.
    private static let measures: Set<String> = ["minutes", "minute", "hours", "hour", "miles", "mile", "km", "kilometers", "pages", "words", "steps",
                                                "dollars", "bucks", "pounds", "lbs", "lb", "kg", "calories", "reps", "sets", "laps"]
    private static let digits = ["a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9,
                                 "ten": 10, "twelve": 12, "fifteen": 15, "twenty": 20]

    /// "Create five TikToks a week" is "Create a TikTok", 5 a week. More than
    /// a week has days, or an amount, is done whole, once a week.
    static func weekly(in title: String) -> (title: String, perWeek: Int)? {
        guard let match = things.first(in: title), let many = Int(match[2]) ?? digits[match[2].lowercased()], many > 0 else { return nil }
        let words = match[3].split(separator: " ").map(String.init)
        guard let last = words.last, !sittings.contains(last.lowercased()) else { return nil }
        guard many <= 7, many == 1 || last.lowercased().hasSuffix("s"), !measures.contains(last.lowercased()) else {
            return (tidy(match[1] + "\(match[2]) \(match[3])" + match[4]), 1)
        }
        let one = (words.dropLast() + [many == 1 ? last : last.singular]).joined(separator: " ")
        let article = one.first.map { "aeiou".contains($0.lowercased()) } == true ? "an" : "a"
        return (tidy("\(match[1])\(article) \(one)\(match[4])"), many)
    }

    private static let pace = Pattern(#",?\s*\b(?:(?:(?:\#(count)|once|twice)\s+(?:or|to)\s+)?(?:\#(count)|once|twice|thrice)\s*(?:times|time|x|days|nights)?\s*(?:a|per|each|every|/)\s*(?:week|wk)|\d\s*x\s*weekly|every single day|every ?day|each day|every other day|per day|a day|daily|nightly|weekly|every week)\b"#)

    /// The words without how often: "Lift for 30 minutes two times a week" is
    /// "Lift for 30 minutes".
    static func withoutPace(_ title: String) -> String {
        let left = tidy(pace.replacing(in: title, with: ""))
        return left.isEmpty ? title : left
    }

    private static let climbing = Pattern(#"^(get|reach|have|hit|grow|gain|earn)\b"#)
    private static let habits = Pattern(#"\b(more|less|better|regularly|often|habit|keep|practice|for \d+ (minutes|hours?))\b|^[a-z]+$"#)

    /// One of these is all that is wanted: a plant is alive at the end of the year or it is not.
    private static let single = Pattern(#"\balive\b|^(hike|climb) (a|1) (mountain|volcano|peak)$|^(\w+ )?(a )?hyrox$"#)

    /// Nobody said, so it is what people usually do. It shows, and one tap
    /// changes it.
    private static func usual(_ known: Plan?, _ wish: Wish) -> Int {
        if single.matches(wish.words) { return 0 }
        if let known {
            // Ending in the thing itself, it is something to get to.
            if known.legs.count > 1, known.legs.last?.isOnce == true { return 0 }
            return known.legs.last { !$0.isOnce }?.perWeek ?? 0
        }
        if isWithout(wish.words) { return 7 }
        return habits.matches(wish.words) ? 3 : 0
    }

    /// "Quit sugar" is a day without sugar, however many.
    private static func without(_ wish: Wish) -> String? {
        if let known = trail(for: wish)?.write(Order(wish: wish, days: 300, startingAt: nil)).legs { return known.first { $0.title.hasPrefix(Climb.without) }?.title }
        guard isWithout(wish.words) else { return nil }
        let thing = wish.words.replacingOccurrences(of: #"^(stop|quit|no more|no|less|give up|cut out|avoid) "#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "my ", with: "")
        // "Interrupting people" can lose whom; other phrases cannot be cut.
        return [thing, thing.replacingOccurrences(of: #" (people|others)$"#, with: "", options: .regularExpression)]
            .map { Climb.without + $0 }.first { $0.count <= 29 } ?? "A day without giving in"
    }

    private static let falling = Pattern(#"^(lower|reduce|decrease|bring down|cut)\b|\bdown to\b"#)

    private static let score = Pattern(#"\d ([a-z]+ ){0,3}score$|\bscore (of|to) \d"#)

    /// A number with a name that no plan is known for: "500 reviews", "140 sharp score".
    private static func plainNumber(_ wish: Wish, from now: Double?) -> Climb.Number? {
        guard let amount = wish.amount, isStanding(amount.unit) || score.matches(wish.words) else { return nil }
        let isDown = wish.from.map { $0 > amount.value } ?? falling.matches(wish.words)
        let start = (now ?? wish.from).flatMap { isDown == ($0 > amount.value) ? $0 : nil }
        return .init(unit: amount.unit, start: start ?? (isDown ? (amount.value * 1.2).rounded(.up) : 0), target: amount.value)
    }
}
