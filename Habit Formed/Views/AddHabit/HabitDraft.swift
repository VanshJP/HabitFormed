import Foundation

/// Everything the add and edit sheet can change, as one value. The sheet
/// edits a draft and writes it to the habit on Save, so Cancel never leaves a
/// half-edited habit behind and "has anything changed" is one comparison.
struct HabitDraft: Equatable {
    var title = ""
    var symbol = "circle.hexagongrid"
    var colorHex = AppColors.tilePalette.first?.hexString ?? "#0D8488"
    var kind: HabitTrackKind = .manual
    var frequency: HabitFrequency = .daily
    var weeklyTarget = 5
    var intervalDays = 3
    /// The health metric, read only when `kind` is `.health`.
    var source: HealthKitSource = .steps
    var targetValue: Double = HealthKitSource.steps.defaultTarget
    var timerDurationSeconds = 1500
    /// The workouts that log it, read only when `kind` is `.workout`.
    var workouts = WorkoutRule(.any)
    var reminderEnabled = false
    var reminderHour = 9
    var reminderMinute = 0
    /// New reminders follow the habit's usual log time by default.
    var reminderLearnsTime = true
    /// Empty is every day.
    var reminderWeekdays: Set<Int> = []
    /// When the habit is usually logged, read once when editing.
    private(set) var usualLogMinute: Int?

    /// The latest days the habit was logged for, newest first, read once
    /// when editing.
    private(set) var recentLogDays: [Date] = []

    /// What the habit's logs have taught so far.
    var learnedReminderTime: ReminderTime? {
        usualLogMinute.map { ReminderTiming.reminder(beforeTypical: $0) }
    }

    /// The weekdays a weekly habit is usually logged on, as many as its
    /// target. Health logs are written by sync, so they say nothing.
    var usualWeekdays: Set<Int>? {
        guard frequency == .weekly, kind != .health else { return nil }
        return ReminderTiming.usualWeekdays(of: recentLogDays, count: weeklyTarget)
    }

    init() {}

    init(habit: Habit) {
        title = habit.title
        symbol = habit.symbol
        colorHex = habit.colorHex
        kind = habit.trackKind
        frequency = habit.frequency
        weeklyTarget = habit.weeklyTarget
        intervalDays = habit.intervalDays
        source = habit.source == .none ? .steps : habit.source
        targetValue = habit.source == .none ? source.defaultTarget : habit.targetValue
        timerDurationSeconds = habit.timerDurationSeconds > 0 ? habit.timerDurationSeconds : 1500
        workouts = habit.workouts ?? workouts
        reminderEnabled = habit.reminderEnabled
        reminderHour = habit.reminderHour
        reminderMinute = habit.reminderMinute
        // A habit without a reminder yet gets the learning default; one that
        // has a reminder keeps the choice already made.
        reminderLearnsTime = habit.reminderEnabled ? habit.reminderLearnsTime : true
        reminderWeekdays = habit.reminderWeekdays
        usualLogMinute = habit.usualLogMinute
        recentLogDays = Array(habit.completionDates.sorted(by: >).prefix(ReminderTiming.window))
    }

    /// The palette color the fewest habits wear, so each new habit starts
    /// in a color of its own without anyone picking one. Among those, the
    /// one farthest round the palette from the newest habit's, so the grid
    /// alternates hues instead of stepping teal to teal. `used` is every
    /// habit's color, oldest first.
    static func freshColor(after used: [String]) -> String {
        let palette = AppColors.tilePalette.map(\.hexString)
        guard !palette.isEmpty else { return "#0D8488" }
        let counts = Dictionary(used.map { ($0, 1) }, uniquingKeysWith: +)
        let fewest = palette.map { counts[$0, default: 0] }.min() ?? 0
        let open = palette.indices.filter { counts[palette[$0], default: 0] == fewest }
        guard let newest = used.last.flatMap({ palette.firstIndex(of: $0) }) else { return palette[open[0]] }
        func distance(_ index: Int) -> Int {
            let gap = abs(index - newest)
            return min(gap, palette.count - gap)
        }
        return palette[open.max { distance($0) < distance($1) } ?? open[0]]
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var canSave: Bool { !trimmedTitle.isEmpty }

    // MARK: - Linked changes

    /// Interval counts from the last log of a day, so it snaps back to daily when
    /// the habit becomes timer- or HealthKit-tracked.
    mutating func setKind(_ new: HabitTrackKind) {
        kind = new
        if !allowsInterval && frequency == .interval {
            frequency = .daily
        }
        if new == .health {
            targetValue = frequency == .weekly ? source.weeklyDefaultTarget : source.defaultTarget
        }
    }

    var allowsInterval: Bool { kind == .manual || kind == .workout }

    mutating func setSource(_ new: HealthKitSource) {
        source = new
        targetValue = frequency == .weekly ? new.weeklyDefaultTarget : new.defaultTarget
    }

    /// Health targets snap to the cadence's sensible default (30 exercise
    /// minutes a day becomes 150 a week).
    mutating func setFrequency(_ new: HabitFrequency) {
        frequency = new
        if kind == .health {
            targetValue = new == .weekly ? source.weeklyDefaultTarget : source.defaultTarget
        }
    }

    // MARK: - Following the name

    /// How and how often the habit is logged, and the days it reminds on:
    /// what a typed name can fill in besides the glyph.
    struct Plan: Equatable {
        var kind: HabitTrackKind
        var source: HealthKitSource
        var targetValue: Double
        var timerDurationSeconds: Int
        var workouts: WorkoutRule
        var frequency: HabitFrequency
        var weeklyTarget: Int
        var intervalDays: Int
        var reminderWeekdays: Set<Int>
    }

    var plan: Plan {
        get {
            Plan(kind: kind, source: source, targetValue: targetValue, timerDurationSeconds: timerDurationSeconds,
                 workouts: workouts, frequency: frequency, weeklyTarget: weeklyTarget, intervalDays: intervalDays,
                 reminderWeekdays: reminderWeekdays)
        }
        set {
            kind = newValue.kind
            source = newValue.source
            targetValue = newValue.targetValue
            timerDurationSeconds = newValue.timerDurationSeconds
            workouts = newValue.workouts
            frequency = newValue.frequency
            weeklyTarget = newValue.weeklyTarget
            intervalDays = newValue.intervalDays
            reminderWeekdays = newValue.reminderWeekdays
        }
    }

    /// Fills in what the name says (`HabitGuess`): the glyph, and the plan.
    /// Each changes only while it still holds what the name last put there
    /// (`named`, kept up here), so one the person set stays theirs; where the
    /// name stops saying something, it goes back to `base`.
    mutating func follow(_ guess: HabitGuess, named: inout HabitDraft, base: HabitDraft) {
        if symbol == named.symbol {
            symbol = guess.symbol ?? base.symbol
            named.symbol = symbol
        }
        if plan == named.plan {
            var fresh = base
            fresh.apply(guess)
            plan = fresh.plan
            named.plan = plan
        }
    }

    /// What a new habit is called. Its tile says how often, so "Gym 3 times a week" is
    /// Gym, unless the plan is no longer what the name says (`named`).
    func newTitle(named: HabitDraft) -> String {
        let guess = HabitGuess.read(title)
        return guess.hasSchedule && plan == named.plan ? guess.title : trimmedTitle
    }

    /// The plan a guess gives: Health for a metric, a timer for a length, workouts
    /// for a name about working out, and its schedule.
    mutating func apply(_ guess: HabitGuess) {
        if let source = guess.source {
            kind = .health
            self.source = source
        } else if let minutes = guess.minutes {
            kind = .timer
            timerDurationSeconds = minutes * 60
        } else if let workouts = guess.workouts {
            kind = .workout
            self.workouts = workouts
        }
        if let frequency = guess.frequency { self.frequency = frequency }
        if let count = guess.weeklyTarget { weeklyTarget = count }
        if let days = guess.intervalDays { intervalDays = days }
        if let days = guess.weekdays { reminderWeekdays = days }
        if kind == .health {
            targetValue = guess.target ?? (frequency == .weekly ? source.weeklyDefaultTarget : source.defaultTarget)
        }
    }

    // MARK: - Reminder time

    var reminderTime: Date {
        get {
            Calendar.current.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: Date()) ?? Date()
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminderHour = parts.hour ?? 9
            reminderMinute = parts.minute ?? 0
        }
    }

    // MARK: - Writing

    private var finalSource: HealthKitSource { kind == .health ? source : .none }
    private var finalTimer: Int { kind == .timer ? timerDurationSeconds : 0 }
    private var finalWorkouts: WorkoutRule? { kind == .workout ? workouts : nil }
    private var finalTarget: Double { kind == .health ? targetValue : 1 }

    func apply(to habit: Habit) {
        habit.title = trimmedTitle
        habit.symbol = symbol
        habit.colorHex = colorHex
        habit.frequencyRaw = frequency.rawValue
        habit.weeklyTarget = weeklyTarget
        habit.intervalDays = intervalDays
        habit.sourceRaw = finalSource.rawValue
        habit.targetValue = finalTarget
        habit.timerDurationSeconds = finalTimer
        habit.workouts = finalWorkouts
        habit.reminderEnabled = reminderEnabled
        habit.reminderHour = reminderHour
        habit.reminderMinute = reminderMinute
        habit.reminderLearnsTime = reminderLearnsTime
        habit.reminderWeekdays = reminderWeekdays
    }

    func makeHabit(sortOrder: Int) -> Habit {
        let habit = Habit(
            title: trimmedTitle,
            symbol: symbol,
            colorHex: colorHex,
            frequency: frequency,
            weeklyTarget: weeklyTarget,
            intervalDays: intervalDays,
            source: finalSource,
            targetValue: finalTarget,
            timerDurationSeconds: finalTimer,
            reminderEnabled: reminderEnabled,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            reminderLearnsTime: reminderLearnsTime,
            reminderWeekdays: reminderWeekdays,
            sortOrder: sortOrder
        )
        habit.workouts = finalWorkouts
        return habit
    }
}
