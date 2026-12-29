import Foundation

/// How a goal is measured. Never asked for in these words: `GoalGuess` reads
/// it from what was typed. Persisted by raw value in `YearGoal.kindRaw`; do
/// not rename them.
nonisolated enum GoalKind: String, CaseIterable, Sendable {
    /// Something that happens one time ("Run a half marathon").
    case once = "milestone"
    /// A total that builds up over the year ("Read 20 books").
    case count = "counter"
    /// A number to get to, up or down ("Bench 225 lb", "15% body fat").
    case reach = "target"
    /// A number to hold all year ("Average 7 hours of sleep").
    case average
    /// Days in a row, kept by a habit on Today ("30 days without caffeine").
    case run
}

/// Where a goal's number comes from, when Apple Health knows it. Persisted by
/// raw value in `YearGoal.healthSourceRaw`; do not rename them.
nonisolated enum GoalHealthSource: String, CaseIterable, Sendable {
    case none
    case vo2Max
    case bodyFatPercentage
    case ytdSteps
    case ytdAvgSleep
    case ytdDistanceKm

    /// A year's running total, which Health counts from January 1 whatever
    /// day the goal was made.
    var isYearTotal: Bool { self == .ytdSteps || self == .ytdDistanceKm || self == .ytdAvgSleep }
}
