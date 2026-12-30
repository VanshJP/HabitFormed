import Foundation

nonisolated extension Guide {
    /// A leg before it is sized to the time there is. `times` is what suits a
    /// person with room to spare, `most` what is ever worth doing.
    struct Draft: Equatable, Sendable {
        var title: String
        var note = ""
        var times = 1
        var perWeek = 0
        var most: Int?
        var gate: Double?
        var adds: Double = 0
        var health: HealthKind?
        /// Already sized: the amount in its title depends on its times.
        var isSized = false
        /// Days between times, when less than once a week.
        var everyDays = 0

        var weeks: Double { Climb.Leg.weeks(times: times, perWeek: perWeek, everyDays: everyDays) }

        /// Done once.
        static func once(_ title: String, _ note: String = "", adds: Double = 0, health: HealthKind? = nil) -> Draft {
            Draft(title: title, note: note, adds: adds, health: health)
        }

        /// Done `times` times, so many a week.
        static func often(_ title: String, _ times: Int, _ perWeek: Int, _ note: String = "", health: HealthKind? = nil, most: Int? = nil) -> Draft {
            Draft(title: title, note: note, times: times, perWeek: perWeek, most: most, health: health)
        }
    }
}
