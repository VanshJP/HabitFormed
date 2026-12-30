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
        var dial = sum(self)
        let was = sum(before(today, calendar: calendar))
        if was.way == dial.way, dial.way == .level || dial.way == .left && was.value >= dial.value || dial.way == .done && was.value <= dial.value {
            dial.morning = was.value
        }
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
        if leg.adds != 0 { return total(notch: leg.adds) }
        if isByTheWeek(leg) { return leg.isSlow ? .once(isDone: isTaken) : thisWeek(leg, on: today, calendar: calendar) }
        var dial = stage(leg)
        if leg.perWeek == 7 { dial.week = week(of: leg, on: today, calendar: calendar) }
        return dial
    }

    /// Goes on week after week, or until its number gets there: there is no
    /// saying how many times that takes.
    private func isByTheWeek(_ leg: Leg) -> Bool { leg.goesOn || leg.adds == 0 && leg.gate != nil && number != nil }

    /// The steps that its dial counts, the last one first. Turning it down takes
    /// them back in that order.
    func counted(by leg: Leg, on date: Date, calendar: Calendar = .current) -> [Step] {
        var counted = steps.filter { $0.legID == leg.id }
        if leg.adds != 0 {
            let last = readings.map(\.at).max() ?? .distantPast
            counted.removeAll { $0.at <= last }
        } else if isByTheWeek(leg), let week = calendar.dateInterval(of: .weekOfYear, for: date) {
            // Whatever comes round, also of a step since taken off its plan.
            let once = Set(legs.filter(\.isOnce).map(\.id))
            counted = steps.filter { !once.contains($0.legID) && $0.day >= week.start && $0.day < week.end }
        }
        return counted.sorted { ($0.day, $0.at) > ($1.day, $1.at) }
    }

    /// What goes on is counted a week at a time. A day can hold several.
    private func thisWeek(_ leg: Leg, on today: Date, calendar: Calendar) -> Dial {
        var dial = Dial.done(Double(counted(by: leg, on: today, calendar: calendar).count), of: Double(leg.perWeek), "this week")
        dial.isByWeek = true
        if leg.perWeek == 7 { dial.week = week(of: leg, on: today, calendar: calendar) }
        return dial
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
        if let counter { return total(notch: counter.adds) }
        if needsReadings, let number { return reading(number, now: numberNow) }
        guard let leg = currentLeg else { return .once(isDone: true) }
        if leg.goesOn { return thisWeek(leg, on: today, calendar: calendar) }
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

    /// Of this stretch of the plan only; the rest is in `progress`.
    private func stage(_ leg: Leg) -> Dial {
        .done(Double(done(leg)), of: Double(leg.times), leg.times == 1 ? "time" : "times")
    }

    /// Where the steps have brought its number. One that comes down is what is
    /// left of it.
    private func total(notch: Double) -> Dial {
        guard let number else { return .once(isDone: false) }
        let money = number.isMoney ? number.unit : ""
        if number.goesDown {
            let many = number.words
            return .left(numberNow - number.target, notch: abs(notch), many.isEmpty ? "left" : "\(many) left", money: money)
        }
        return .done(numberNow, of: number.target, number.words, whole: number.text(number.target), notch: abs(notch), money: money)
    }

    private func reading(_ number: Number, now: Double) -> Dial {
        let notch = notch(number, now: now)
        let text = number.isTime ? Number.clock(now) : now.formatted(.number.precision(.fractionLength(notch == notch.rounded() ? 0 : 1)))
        let going = "going to \(number.isTime ? Number.clock(number.target) : number.target.formatted(.number.precision(.fractionLength(0...1))))"
        let words = number.words.isEmpty ? going.firstUppercased : "\(number.words), \(going)"
        let short = number.isMoney ? number.unit + text : number.isTime || number.unit.isEmpty ? text
            : number.unit == "%" ? text + "%" : "\(text) \(now == 1 ? Dial.single(number.unit) : number.unit)"
        return Dial(value: now, notch: notch, way: .level, words: words, text: text, short: short, plain: number.words, isTime: number.isTime,
                    isWeighed: notch == 0.1 && ["lb", "kg", "%"].contains(number.unit))
    }

    private func notch(_ number: Number, now: Double) -> Double {
        // A marathon is not chased a second at a time.
        if number.isTime { return number.target >= 3_600 ? 60 : 1 }
        // Weight on a bar moves a plate at a time.
        if isLift { return number.unit == "kg" ? 2.5 : 5 }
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
