import Foundation
import SwiftData

/// The goal's number, as it was given.
@Model
final class Reading {
    var at: Date = Date()
    var value: Double = 0
    /// What it is in Apple Health. Nil when it was given by hand.
    var healthID: UUID?
    var goal: Goal?

    init(at: Date, value: Double, healthID: UUID? = nil) {
        self.at = at
        self.value = value
        self.healthID = healthID
    }
}
