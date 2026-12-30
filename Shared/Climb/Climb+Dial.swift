import Foundation

/// The instrument's sums. Unlike a day's choice, they count today's steps.
nonisolated extension Climb {
    static var without: String { "A day without " }

    /// For a goal on any day, asked of or not.
    func dial(on date: Date, calendar: Calendar = .current) -> Dial {
        let today = calendar.startOfDay(for: date)
        var dial: Dial
        if let summitedAt {
            dial = withoutDial() ?? .left(0, "left, done \(summitedAt.formatted(.dateTime.month(.abbreviated).day()))")
            if dial.way == .left { dial.short = "done" }
        } else if !hasStarted(on: today, calendar: calendar) {
            dial = .days(calendar.days(from: today, to: startsOn), "until it starts")
        } else {
            switch day(today, calendar: calendar) {
            case .asks(let leg), .done(let leg): return self.dial(for: .step(leg), on: today, calendar: calendar)
            case .waits(let until): dial = .days(calendar.days(from: today, to: until), "to go")
            default: dial = since(today, calendar: calendar) { $0.resting(on: today, calendar: calendar) }
            }
        }
        dial.progress = altitude
        return dial
    }

    /// For one row of a day.
    func dial(for kind: Ask.Kind, on date: Date, calendar: Calendar = .current) -> Dial {
        let today = calendar.startOfDay(for: date)
        var dial = since(today, calendar: calendar) { climb in
            switch kind {
            case .step(let leg): climb.step(leg, on: today, calendar: calendar)
            case .number(let number, _): climb.reading(number, now: climb.numberNow)
            }
        }
        dial.progress = altitude
        return dial
    }

    /// A sum, with what it came to before the day began.
    private func since(_ today: Date, calendar: Calendar, _ sum: (Climb) -> Dial) -> Dial {
        var before = self, dial = sum(self)
        before.steps.removeAll { $0.day == today }
        before.readings.removeAll { calendar.isDate($0.at, inSameDayAs: today) }
        if let done = summitedAt, calendar.isDate(done, inSameDayAs: today) { before.summitedAt = nil }
        let was = sum(before)
        if was.way == dial.way, dial.way == .level || dial.way == .left && was.value >= dial.value { dial.morning = was.value }
        return dial
    }

    /// The leg whose steps move the number, when the goal is a count or total.
    private var counter: Leg? { number == nil ? nil : legs.last { $0.adds > 0 && $0.gate != nil } ?? legs.last { $0.adds > 0 } }

    private func step(_ leg: Leg, on today: Date, calendar: Calendar) -> Dial {
        let isTaken = steps.contains { $0.legID == leg.id && $0.day == today }
        if leg.isOnce { return .once(isDone: isTaken || isDone(leg)) }
        if leg.title.hasPrefix(Self.without), var days = withoutDial() {
            days.week = week(of: leg, on: today, calendar: calendar)
            return days
        }
        if leg.perWeek == 7, leg.adds == 0 {
            var dial = stage(leg)
            dial.week = week(of: leg, on: today, calendar: calendar)
            return dial
        }
        if let counter { return remaining(notch: leg.adds > 0 ? leg.adds : counter.adds) }
        guard number != nil, leg.gate != nil else { return stage(leg) }
        if leg.isSlow { return .left(isTaken ? 0 : 1, "left for now") }
        guard let week = calendar.dateInterval(of: .weekOfYear, for: today) else { return stage(leg) }
        let paced = Set(legs.filter { !$0.isOnce }.map(\.id))
        let done = steps.count { paced.contains($0.legID) && $0.day >= week.start && $0.day <= today }
        // No more than there are days still open to take them on.
        let days = calendar.days(from: today, to: week.end) - (isTaken ? 1 : 0)
        return .left(Double(min(leg.perWeek - done, days)), "left this week")
    }

    /// Every step of the week that comes round, not only this leg's: a longer
    /// leg begun on Wednesday does not clear Tuesday.
    private func week(of leg: Leg, on today: Date, calendar: Calendar) -> WeekKeys? {
        guard let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start else { return nil }
        let ids = Set(legs.filter { !$0.isOnce }.map(\.id))
        let taken = Set(steps.filter { ids.contains($0.legID) }.map { calendar.days(from: start, to: $0.day) })
        let names = calendar.veryShortStandaloneWeekdaySymbols, first = calendar.firstWeekday - 1
        return WeekKeys(isDown: (0..<7).map(taken.contains), today: calendar.days(from: start, to: today),
                        letters: (0..<7).map { names[(first + $0) % 7] })
    }

    private func resting(on today: Date, calendar: Calendar) -> Dial {
        if let days = withoutDial() { return days }
        if let counter { return remaining(notch: counter.adds) }
        if needsReadings, let number { return reading(number, now: numberNow) }
        guard let leg = currentLeg else { return .once(isDone: true) }
        return leg.isOnce ? .once(isDone: false) : stage(leg)
    }

    /// Days gone without, all of them: a missed day takes none back.
    private func withoutDial() -> Dial? {
        let kept = legs.filter { $0.title.hasPrefix(Self.without) }
        guard let now = kept.first(where: { $0.id == currentLeg?.id }) ?? kept.last else { return nil }
        // Days, however many times each was pulled.
        let ids = Set(kept.map(\.id))
        let count = Set(steps.filter { ids.contains($0.legID) }.map(\.day)).count
        let days = count == 1 ? "day" : "days"
        return Dial(value: Double(count), notch: 1, way: .done, words: "\(days) without \(now.title.dropFirst(Self.without.count))",
                    text: "\(count)", short: "\(count) \(days)")
    }

    /// Times left of this stretch of the plan only; the rest is in `progress`.
    private func stage(_ leg: Leg) -> Dial {
        let left = isDone(leg) ? 0 : leg.times - done(leg)
        // Under "Run 4 miles" a bare number could be the miles.
        let words = leg.title.contains(where: \.isNumber) ? left == 1 ? "more time" : "more times" : "left"
        return .left(Double(left), words)
    }

    private func remaining(notch: Double) -> Dial {
        guard let number else { return .once(isDone: false) }
        let left = max(number.goesDown ? numberNow - number.target : number.target - numberNow, 0)
        let many = number.words
        let words = many.isEmpty ? "left" : "\(left == 1 ? Dial.single(many) : many) left"
        return .left(left, notch: notch, words, money: number.isMoney ? number.unit : "")
    }

    private func reading(_ number: Number, now: Double) -> Dial {
        let notch = notch(number, now: now)
        let text = number.isTime ? Number.clock(now) : now.formatted(.number.precision(.fractionLength(notch == notch.rounded() ? 0 : 1)))
        let going = "going to \(number.isTime ? Number.clock(number.target) : number.target.formatted(.number.precision(.fractionLength(0...1))))"
        let words = number.words.isEmpty ? going.firstUppercased : "\(number.words), \(going)"
        let short = number.isMoney ? number.unit + text : number.isTime || number.unit.isEmpty ? text
            : number.unit == "%" ? text + "%" : "\(text) \(now == 1 ? Dial.single(number.unit) : number.unit)"
        return Dial(value: now, notch: notch, way: .level, words: words, text: text, short: short, isTime: number.isTime,
                    isWeighed: notch == 0.1 && ["lb", "kg", "%"].contains(number.unit))
    }

    private func notch(_ number: Number, now: Double) -> Double {
        // A marathon is not chased a second at a time.
        if number.isTime { return number.target >= 3_600 ? 60 : 1 }
        // Weight on a bar moves a plate at a time.
        let lifts = ["Bench", "Squat", "Deadlift", "Press"]
        if legs.contains(where: { leg in leg.gate != nil && lifts.contains { leg.title.hasPrefix($0) } }) {
            return number.unit == "kg" ? 2.5 : 5
        }
        if ["lb", "kg", "%", "hours"].contains(number.unit) { return 0.1 }
        let size = max(abs(number.target), abs(now))
        if number.isMoney { return size < 2_000 ? 1 : size < 20_000 ? 100 : 1_000 }
        return size < 100_000 ? 1 : size < 1_000_000 ? 100 : 1_000
    }
}

nonisolated extension Climb.Number {
    /// The unit as it is read under a figure.
    var words: String {
        switch unit {
        case "$": "dollars"
        case "€": "euros"
        case "£": "pounds"
        case "lb": "pounds"
        case "kg": "kilos"
        case "%": "percent"
        case "bpm": "beats a minute"
        case "push ups": "push-ups"
        case "pull ups": "pull-ups"
        case Self.time: ""
        default: unit
        }
    }
}
