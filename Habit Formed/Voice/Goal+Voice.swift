import Foundation
import SwiftData

extension Goal {
    /// Takes away exactly what one sentence wrote. `uncheck` would take the
    /// day's last step, which may not be it.
    func erase(_ change: Receipt.Change) {
        func same(_ a: Date, _ b: Date) -> Bool { abs(a.timeIntervalSince(b)) < 0.000_5 }
        for taken in change.steps {
            guard let step = (steps ?? []).first(where: { $0.legID == taken.legID && same($0.at, taken.at) }) else { continue }
            TakenBack.add(id, step.day)
            steps?.removeAll { $0 === step }
            modelContext?.delete(step)
        }
        if let written = change.written,
           let mine = (readings ?? []).first(where: { same($0.at, written.at) && $0.value == written.value }) {
            readings?.removeAll { $0 === mine }
            modelContext?.delete(mine)
            for old in change.replaced {
                let reading = Reading(at: old.at, value: old.value)
                modelContext?.insert(reading)
                reading.goal = self
            }
        }
        settle()
    }
}
