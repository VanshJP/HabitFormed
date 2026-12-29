import Foundation
import SwiftData

/// Turns what was typed into the thing itself: a habit on Today, a square on
/// the board, or both.
enum GoalMaker {
    /// What an add made, and the one next step worth offering.
    struct Added {
        var habit: Habit?
        var goal: YearGoal?
        var next: NextStep?

        var title: String { goal?.title ?? habit?.title ?? "" }
    }

    /// One tap that makes the thing just added easier to keep.
    enum NextStep {
        /// A small habit that gets the goal done.
        case addHabit(GoalReading)
        /// A habit already on Today that does.
        case link(Habit)
        case remind(ReminderSuggestion)

        var label: String {
            switch self {
            case .addHabit(let reading): "\(reading.title), \(reading.choice.lowercased())"
            case .link(let habit): "Stack \(habit.title) under it"
            case .remind(let suggestion): "Remind me at \(suggestion.time.label)"
            }
        }

        /// Where it goes, on the goal's sheet.
        var place: String {
            if case .link = self { "Already on Today" } else { "Add to Today" }
        }

        var symbol: String {
            switch self {
            case .addHabit(let reading): reading.symbol
            case .link(let habit): habit.symbol
            case .remind: "bell.fill"
            }
        }
    }

    static func add(_ reading: GoalReading, year: Int, in context: ModelContext) -> Added {
        let habits = allHabits(in: context)
        let goals = (try? context.fetch(FetchDescriptor<YearGoal>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        let color = HabitDraft.freshColor(after: usedColors(habits: habits, goals: goals))
        guard case .goal(let kind) = reading.shape else {
            let habit = makeHabit(reading.habitPhrase, colorHex: color, habits: habits, in: context)
            try? context.save()
            return Added(habit: habit, next: reminder(for: habit, habits: habits))
        }

        let goal = YearGoal(title: reading.title, year: year, kind: kind, symbol: reading.symbol, colorHex: color,
                            target: reading.target, unit: reading.unit, health: reading.health, date: reading.date)
        context.insert(goal)
        var added = Added(goal: goal)
        if kind == .run {
            // The run is kept by a habit on Today, in the same color.
            let habit = makeHabit(reading.habitPhrase, colorHex: color, habits: habits, in: context)
            habit.runTarget = reading.target.safeRounded
            goal.habitIDs = [habit.id]
            added.habit = habit
        } else if !(goal.healthSource.isYearTotal && kind == .count) {
            added.next = nextStep(for: goal, habits: habits, year: year)
        }
        try? context.save()
        return added
    }

    /// Takes the offered step.
    static func take(_ step: NextStep, for added: Added, year: Int, in context: ModelContext) -> Habit? {
        switch step {
        case .addHabit(let reading):
            let habit = makeHabit(reading.habitPhrase, colorHex: added.goal?.colorHex ?? "#0D8488", habits: allHabits(in: context), in: context)
            added.goal?.habitIDs.append(habit.id)
            try? context.save()
            return habit
        case .link(let habit):
            added.goal?.habitIDs.append(habit.id)
            try? context.save()
            return nil
        case .remind(let suggestion):
            guard let habit = added.habit else { return nil }
            habit.reminderEnabled = true
            habit.reminderLearnsTime = true
            habit.reminderHour = suggestion.time.hour
            habit.reminderMinute = suggestion.time.minute
            try? context.save()
            return habit
        }
    }

    /// The habit that would get `goal` done, or the one already on Today.
    static func nextStep(for goal: YearGoal, habits: [Habit], year: Int) -> NextStep? {
        guard let phrase = GoalCoach.habit(for: goal.title),
              let reading = GoalGuess.read(phrase, year: year).first(where: \.isHabit) else { return nil }
        let verb = phrase.split(separator: " ").first.map { $0.lowercased() } ?? ""
        let same = habits.first { habit in
            habit.isActive(on: Date()) && !goal.habitIDs.contains(habit.id)
                && habit.title.lowercased().split(separator: " ").contains { $0.hasPrefix(verb) }
        }
        if let same { return .link(same) }
        return goal.habitIDs.isEmpty ? .addHabit(reading) : nil
    }

    // MARK: - Parts

    private static func allHabits(in context: ModelContext) -> [Habit] {
        (try? context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)]))) ?? []
    }

    private static func usedColors(habits: [Habit], goals: [YearGoal]) -> [String] {
        (habits.map { ($0.createdAt, $0.colorHex) } + goals.map { ($0.createdAt, $0.colorHex) })
            .sorted { $0.0 < $1.0 }
            .map(\.1)
    }

    private static func makeHabit(_ phrase: String, colorHex: String, habits: [Habit], in context: ModelContext) -> Habit {
        let guess = HabitGuess.read(phrase)
        var draft = HabitDraft()
        draft.title = guess.title.isEmpty ? phrase : guess.title
        // The timer says its length, so the name need not.
        if guess.source == nil, guess.minutes != nil {
            let bare = draft.title.replacing(/\s*(?:for\s+)?\d+\s*-?(?:minutes?|mins?|m|hours?|hrs?|h)\b/.ignoresCase(), with: "")
                .trimmingCharacters(in: .whitespaces)
            if !bare.isEmpty { draft.title = bare }
        }
        draft.symbol = guess.symbol ?? draft.symbol
        draft.colorHex = colorHex
        draft.apply(guess)
        let habit = draft.makeHabit(sortOrder: (habits.map(\.sortOrder).max() ?? -1) + 1)
        context.insert(habit)
        return habit
    }

    private static func reminder(for habit: Habit, habits: [Habit]) -> NextStep? {
        guard habit.trackKind != .health else { return nil }
        let routine = habits.compactMap { other in other.usualLogMinute.map { (title: other.title, minute: $0) } }
        return ReminderSuggestion.suggest(for: habit.title, routine: routine).map { .remind($0) }
    }
}
