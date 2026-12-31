import HealthKit

/// Weight and body fat, for the goals whose number is read from Apple Health.
extension HealthWatch {
    /// Where it stands, unless it was last weighed too long ago to say.
    static func latest(_ kind: HealthNumber, unit: String) async -> Double? {
        let from = Calendar.current.date(byAdding: .day, value: -30, to: .now)
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: kind.type, predicate: HKQuery.predicateForSamples(withStart: from, end: nil))],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1
        )
        return try? await query.result(for: store).first.map { kind.value(of: $0, in: unit) }
    }

    /// Brings every such goal up to date. Whether anything changed.
    static func readBody() async -> Bool {
        var changed = false
        for kind in HealthNumber.allCases {
            let goals = Store.goals().filter { $0.health == kind }
            guard let from = goals.map(\.createdAt).min() else { continue }
            // Health cannot be read while the phone is locked; the next call does.
            guard let samples = try? await HKSampleQueryDescriptor(
                predicates: [.quantitySample(type: kind.type, predicate: HKQuery.predicateForSamples(withStart: from, end: nil))], sortDescriptors: []
            ).result(for: store) else { continue }
            let held = Set(goals.flatMap { $0.readings ?? [] }.compactMap(\.healthID))
            let gone = await deleted(among: held.subtracting(samples.map(\.uuid)), of: kind)
            // One may have been deleted while Health was read.
            for goal in Store.goals() where goal.health == kind {
                let before = goal.climb
                if !gone.isEmpty { goal.forget(gone) }
                for sample in HealthReadings.due(samples.map { .init(id: $0.uuid, at: $0.endDate, value: kind.value(of: $0, in: goal.unit)) },
                                                 for: goal.climb, since: goal.createdAt, now: .now) {
                    goal.record(sample.value, at: sample.at, healthID: sample.id)
                }
                let after = goal.climb
                if after.readings != before.readings { changed = true }
                if after.isSummited, !before.isSummited { UserDefaults.standard.set(goal.id.uuidString, forKey: Setting.reached) }
            }
        }
        return changed
    }

    /// Only what Health says was deleted. One it no longer shows may be from
    /// before the days it was let to read.
    private static func deleted(among ids: Set<UUID>, of kind: HealthNumber) async -> Set<UUID> {
        guard !ids.isEmpty else { return [] }
        let query = HKAnchoredObjectQueryDescriptor(
            predicates: [.quantitySample(type: kind.type, predicate: HKQuery.predicateForObjects(with: ids))], anchor: nil
        )
        return Set((try? await query.result(for: store))?.deletedObjects.map(\.uuid) ?? []).intersection(ids)
    }
}

nonisolated extension HealthNumber {
    var type: HKQuantityType { HKQuantityType(self == .weight ? .bodyMass : .bodyFatPercentage) }

    /// To the tenth, as a scale is read. Health keeps 15% as 0.15.
    func value(of sample: HKQuantitySample, in unit: String) -> Double {
        let value = switch self {
        case .weight: sample.quantity.doubleValue(for: unit == "kg" ? .gramUnit(with: .kilo) : .pound())
        case .fat: sample.quantity.doubleValue(for: .percent()) * 100
        }
        return (value * 10).rounded() / 10
    }
}
