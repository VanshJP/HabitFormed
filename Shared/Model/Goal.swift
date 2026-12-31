import Foundation
import SwiftData

/// Something you want from the year: a mountain, and the trail up it.
@Model
final class Goal {
    var id: UUID = UUID()
    /// As it was typed: "Run a half marathon".
    var title: String = ""
    /// In few words: "Half marathon".
    var name: String = ""
    var createdAt: Date = Date()
    /// The `DayKey`s of the day it starts and the day it is for.
    private var startsKey: Int = 0
    private var summitKey: Int = 0
    /// Nobody said a day, so `summitOn` is only the end of the year.
    var isUndated: Bool = false
    var summitedAt: Date?
    /// The goal it is for, when it was made for another.
    var partOf: UUID?
    /// Its place in the range.
    var place: Int = 0
    /// The shape of its mountain, and its rock.
    var seed: Int = 1
    var tone: Int = 0

    var hasNumber: Bool = false
    var unit: String = ""
    var numberStart: Double = 0
    var numberTarget: Double = 0
    /// What of Apple Health its number is read from, or empty when it is given
    /// by hand.
    var healthRaw: String = ""

    @Relationship(deleteRule: .cascade, inverse: \Leg.goal) var legs: [Leg]? = []
    @Relationship(deleteRule: .cascade, inverse: \Step.goal) var steps: [Step]? = []
    @Relationship(deleteRule: .cascade, inverse: \Reading.goal) var readings: [Reading]? = []

    init(title: String, name: String, startsOn: Date, summitOn: Date) {
        self.title = title
        self.name = name
        startsKey = DayKey.key(startsOn)
        summitKey = DayKey.key(summitOn)
    }

    var startsOn: Date {
        get { DayKey.date(startsKey) }
        set { startsKey = DayKey.key(newValue) }
    }

    var summitOn: Date {
        get { DayKey.date(summitKey) }
        set { (summitKey, isUndated) = (DayKey.key(newValue), false) }
    }

    var health: HealthNumber? {
        get { HealthNumber(rawValue: healthRaw) }
        set { healthRaw = newValue?.rawValue ?? "" }
    }

    var trail: [Leg] { (legs ?? []).sorted { $0.order < $1.order } }

    var climb: Climb {
        Climb(
            id: id, title: title, name: name, startsOn: startsOn, summitOn: summitOn, isUndated: isUndated, summitedAt: summitedAt,
            partOf: partOf, place: place, seed: seed, tone: tone,
            number: hasNumber ? .init(unit: unit, start: numberStart, target: numberTarget) : nil,
            legs: trail.map(\.value),
            steps: (steps ?? []).map { .init(legID: $0.legID, day: $0.day, at: $0.at, adds: $0.adds) }.sorted { $0.at < $1.at },
            readings: (readings ?? []).map { .init(at: $0.at, value: $0.value, healthID: $0.healthID) }.sorted { $0.at < $1.at }
        )
    }
}

// MARK: - Writing

extension Goal {
    /// Takes a step. By hand a day can hold as many as were done; Apple Health
    /// speaks for a day once. `adds` is how much this one was, when it was not
    /// the usual amount.
    @discardableResult
    func check(_ legID: UUID, on date: Date = .now, at time: Date = .now, adds: Double? = nil, fromHealth: Bool = false) -> Bool {
        let day = DayKey.key(date)
        guard let leg = trail.first(where: { $0.id == legID }) else { return false }
        if fromHealth, (steps ?? []).contains(where: { $0.legID == legID && $0.dayKey == day }) { return false }
        let step = Step(legID: legID, dayKey: day, at: time, adds: adds ?? leg.adds, fromHealth: fromHealth)
        modelContext?.insert(step)
        step.goal = self
        settle()
        return true
    }

    /// Takes back the last step of a leg on a day.
    func uncheck(_ legID: UUID, on date: Date = .now) {
        let day = DayKey.key(date)
        guard let step = (steps ?? []).filter({ $0.legID == legID && $0.dayKey == day }).max(by: { $0.at < $1.at }) else { return }
        TakenBack.add(id, date)
        steps?.removeAll { $0 === step }
        modelContext?.delete(step)
        settle()
    }

    /// Writes the goal's number down, one reading a day. `healthID` is what it was
    /// in Apple Health, when it came from there.
    func record(_ value: Double, at time: Date = .now, healthID: UUID? = nil) {
        for old in readings ?? [] where Calendar.current.isDate(old.at, inSameDayAs: time) {
            readings?.removeAll { $0 === old }
            modelContext?.delete(old)
        }
        let reading = Reading(at: time, value: value, healthID: healthID)
        modelContext?.insert(reading)
        reading.goal = self
        settle()
    }

    /// Takes off what was since deleted from Apple Health.
    func forget(_ healthIDs: Set<UUID>) {
        for old in readings ?? [] where old.healthID.map(healthIDs.contains) == true {
            readings?.removeAll { $0 === old }
            modelContext?.delete(old)
        }
        settle()
    }

    /// Reaches the top once nothing is left of the trail, and comes back down
    /// if the step that did it is taken back.
    func settle() {
        var climb = climb
        climb.summitedAt = nil
        let isDone = climb.isReached
        if isDone, summitedAt == nil { summitedAt = .now }
        if !isDone { summitedAt = nil }
    }
}
