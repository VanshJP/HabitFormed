import Foundation
import SwiftData

/// Makes what was typed, said or read from a photo: what comes round every week is a
/// habit on Today, and everything else a goal.
enum Adding {
    /// What it came to, in a few words: "Added 2 goals and 1 habit".
    static func add(_ drafts: [GoalDraft]) -> String {
        let today = Calendar.current.startOfDay(for: .now)
        var place = (Store.goals().map(\.place).max() ?? -1) + 1
        var (habits, goals) = ([String](), [String]())
        for draft in drafts {
            if draft.isHabit, let plan = draft.plan {
                if let title = habit(plan) { habits.append(title) }
            } else if let (plan, reading) = draft.begun {
                let goal = Goal.add(plan, startsOn: today, place: place, health: draft.health, isUnsaid: reading == nil)
                if let reading { goal.record(reading) }
                goals.append(goal.title)
                place += 1
            }
        }
        Store.didChange()
        if habits.count + goals.count == 1 { return "\((habits + goals)[0]) added" }
        let parts = [(goals.count, "goal"), (habits.count, "habit")].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)\($0.0 == 1 ? "" : "s")" }
        return parts.isEmpty ? "Already there" : "Added \(parts.formatted(.list(type: .and)))"
    }

    /// Nil when there is one of that name already.
    @discardableResult
    static func habit(_ plan: Plan) -> String? {
        guard let leg = plan.legs.first else { return nil }
        // "Quit sugar" is better on a tile than the day it asks for.
        let title = leg.title.hasPrefix(Climb.without) ? plan.title : leg.title
        let habits = HabitStore.habits()
        guard !habits.contains(where: { $0.title.localizedCaseInsensitiveCompare(title) == .orderedSame }) else { return nil }
        let guess = HabitGuess.read(title)
        var draft = HabitDraft()
        draft.symbol = guess.symbol ?? draft.symbol
        draft.colorHex = HabitDraft.freshColor(after: habits.sorted { $0.createdAt < $1.createdAt }.map(\.colorHex))
        draft.apply(guess)
        draft.title = title
        if leg.isSlow {
            (draft.frequency, draft.intervalDays) = (.interval, leg.everyDays)
        } else {
            (draft.frequency, draft.weeklyTarget) = leg.perWeek >= 7 ? (.daily, 7) : (.weekly, leg.perWeek)
        }
        HabitStore.context.insert(draft.makeHabit(sortOrder: (habits.map(\.sortOrder).max() ?? -1) + 1))
        try? HabitStore.context.save()
        return title
    }
}
