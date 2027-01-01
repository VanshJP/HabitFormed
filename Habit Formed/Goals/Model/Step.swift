import Foundation
import SwiftData

/// One time a leg was done.
@Model
final class Step {
    var legID: UUID = UUID()
    /// The `DayKey` of the day it counts for.
    var dayKey: Int = 0
    var at: Date = Date()
    var adds: Double = 0
    var fromHealth: Bool = false
    var goal: Goal?

    /// The start of that day.
    var day: Date { DayKey.date(dayKey) }

    init(legID: UUID, dayKey: Int, at: Date, adds: Double, fromHealth: Bool) {
        self.legID = legID
        self.dayKey = dayKey
        self.at = at
        self.adds = adds
        self.fromHealth = fromHealth
    }
}
