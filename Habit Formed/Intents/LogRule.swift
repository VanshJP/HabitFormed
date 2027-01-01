import Foundation

/// What "Log this goal" writes, or what it has to ask first.
nonisolated enum LogRule {
    enum Answer: Equatable {
        case entry(Heard.Entry)
        case ask(String)
    }

    /// Things finished one at a time, so saying none means one.
    private static let single: Set<String> = ["books", "posts", "videos", "songs", "episodes", "recipes", "drawings", "paintings"]

    static func entry(_ climb: Climb, amount said: Double?, date: Date = .now, calendar: Calendar = .current) -> Answer {
        let day = calendar.startOfDay(for: date)
        let leg = climb.currentLeg?.id ?? UUID()
        func step(_ amount: Double?) -> Answer {
            .entry(.init(goalID: climb.id, what: .step(legID: leg, count: 1, amount: amount), words: climb.title, day: day))
        }
        let amount = said.flatMap { $0 > 0 && $0.isFinite ? $0 : nil }
        guard let number = climb.number else { return step(nil) }
        if single.contains(number.unit), !climb.isOnlyNumber { return step(amount ?? 1) }
        // Asked "how many now?", the answer is where it stands, not how many more.
        if climb.needsReadings {
            guard let amount else { return .ask(number.question) }
            return .entry(.init(goalID: climb.id, what: .reading(amount), words: climb.title, day: day))
        }
        guard let amount else { return step(nil) }
        switch Profile(climb).counts {
        case .money: return step(number.goesDown ? -amount : amount)
        case .tally: return step(amount)
        default: return .entry(.init(goalID: climb.id, what: .reading(amount), words: climb.title, day: day))
        }
    }
}
