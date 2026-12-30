import Foundation
import SwiftData

/// The goal's number, as it was given.
@Model
final class Reading {
    var at: Date = Date()
    var value: Double = 0
    var goal: Goal?

    init(at: Date, value: Double) {
        self.at = at
        self.value = value
    }
}
