import Foundation
import SwiftData

extension Goal {
    /// Takes away exactly what one act wrote, and puts back the reading it
    /// replaced.
    func erase(_ change: Receipt.Change) {
        func same(_ a: Date, _ b: Date) -> Bool { abs(a.timeIntervalSince(b)) < 0.000_5 }
        for taken in change.steps {
            (steps ?? []).first { $0.legID == taken.legID && same($0.at, taken.at) }.map(drop)
        }
        if let written = change.written,
           let mine = (readings ?? []).first(where: { same($0.at, written.at) && $0.value == written.value }) {
            drop(mine)
            for old in change.replaced {
                let reading = Reading(at: old.at, value: old.value, healthID: old.healthID)
                modelContext?.insert(reading)
                reading.goal = self
            }
        }
        settle()
    }

    /// Call `settle()` after.
    func drop(_ step: Step) {
        steps?.removeAll { $0 === step }
        modelContext?.delete(step)
    }

    func drop(_ reading: Reading) {
        readings?.removeAll { $0 === reading }
        modelContext?.delete(reading)
    }
}
