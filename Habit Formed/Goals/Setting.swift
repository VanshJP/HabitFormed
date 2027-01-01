import Foundation

/// What the goals remember besides themselves.
nonisolated enum Setting {
    /// Apple Health was asked for the numbers it keeps.
    static let healthNumbersIsOn = "health.numbers.isOn"
    /// It was asked for workouts, which log habits.
    static let workoutsAreOn = "health.workouts.areOn"
}
