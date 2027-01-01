import Foundation
import SwiftData

/// One stretch of a goal's trail. See `Climb.Leg` for what each part means.
@Model
final class Leg {
    var id: UUID = UUID()
    var order: Int = 0
    var title: String = ""
    var note: String = ""
    var times: Int = 1
    var perWeek: Int = 0
    var gate: Double?
    var adds: Double = 0
    var healthRaw: String = ""
    var everyDays: Int = 0
    var goal: Goal?

    init(_ value: Climb.Leg, order: Int) {
        self.id = value.id
        self.order = order
        self.value = value
    }

    var value: Climb.Leg {
        get {
            .init(id: id, title: title, note: note, times: times, perWeek: perWeek, gate: gate, adds: adds,
                  health: HealthKind(rawValue: healthRaw), everyDays: everyDays)
        }
        set {
            title = newValue.title
            note = newValue.note
            times = newValue.goesOn ? 0 : max(1, newValue.times)
            perWeek = min(max(newValue.perWeek, 0), 7)
            gate = newValue.gate
            adds = newValue.adds
            healthRaw = newValue.health?.rawValue ?? ""
            everyDays = max(0, newValue.everyDays)
        }
    }
}
