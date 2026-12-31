import Foundation
import SwiftData

extension Goal {
    /// Takes away exactly what one act wrote, and puts back what it took.
    /// `uncheck` would take the day's last step, which may not be it.
    func erase(_ change: Receipt.Change) {
        func same(_ a: Date, _ b: Date) -> Bool { abs(a.timeIntervalSince(b)) < 0.000_5 }
        for taken in change.steps {
            guard let step = (steps ?? []).first(where: { $0.legID == taken.legID && same($0.at, taken.at) }) else { continue }
            drop(step)
        }
        for step in change.gone ?? [] { put(back: step) }
        if let written = change.written,
           let mine = (readings ?? []).first(where: { same($0.at, written.at) && $0.value == written.value }) {
            readings?.removeAll { $0 === mine }
            modelContext?.delete(mine)
            for old in change.replaced {
                let reading = Reading(at: old.at, value: old.value, healthID: old.healthID)
                modelContext?.insert(reading)
                reading.goal = self
            }
        }
        settle()
    }

    /// Takes steps away, and says what it took to put them back.
    func take(_ taken: [Climb.Step]) -> [Receipt.Gone] {
        let gone = taken.compactMap { taken -> Receipt.Gone? in
            guard let step = (steps ?? []).first(where: { $0.legID == taken.legID && $0.at == taken.at }) else { return nil }
            defer { drop(step) }
            return .init(legID: step.legID, dayKey: step.dayKey, at: step.at, adds: step.adds, fromHealth: step.fromHealth)
        }
        settle()
        return gone
    }

    func put(back gone: Receipt.Gone) {
        let step = Step(legID: gone.legID, dayKey: gone.dayKey, at: gone.at, adds: gone.adds, fromHealth: gone.fromHealth)
        modelContext?.insert(step)
        step.goal = self
    }

    private func drop(_ step: Step) {
        TakenBack.add(id, step.day)
        steps?.removeAll { $0 === step }
        modelContext?.delete(step)
    }
}
