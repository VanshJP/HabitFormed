import HealthKit

/// The goals whose number is read from Apple Health: what is measured now and then,
/// each time it is, and what adds up, as it stands.
extension HealthWatch {
    private static func last(_ kind: HealthNumber, unit: String, within days: Int) async -> HealthReadings.Sample? {
        guard let type = kind.quantity else { return nil }
        let from = Calendar.current.date(byAdding: .day, value: -days, to: .now)
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: from, end: nil))],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1
        )
        return try? await query.result(for: store).first.map { .init(id: $0.uuid, at: $0.endDate, value: kind.value(of: $0, in: unit)) }
    }

    /// Brings every such goal up to date. Whether anything changed.
    static func readNumbers() async -> Bool {
        var changed = false
        for kind in HealthNumber.allCases {
            let ids = Store.goals().filter { $0.health == kind }.map(\.id)
            guard !ids.isEmpty else { continue }
            let before = Store.goals().map(\.climb)
            if kind.isTotal { await readTotal(kind, for: ids) } else { await readSamples(kind) }
            for goal in Store.goals() where goal.health == kind {
                let after = goal.climb
                guard let before = before.first(where: { $0.id == goal.id }) else { continue }
                if after.readings != before.readings || after.isSummited != before.isSummited { changed = true }
            }
        }
        return changed
    }

    private static func readSamples(_ kind: HealthNumber) async {
        let goals = Store.goals().filter { $0.health == kind }
        // Health cannot be read while the phone is locked; the next call does.
        guard let type = kind.quantity, let from = goals.map(\.createdAt).min(), let samples = try? await HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: from, end: nil))], sortDescriptors: []
        ).result(for: store) else { return }
        let held = Set(goals.flatMap { $0.readings ?? [] }.compactMap(\.healthID))
        let gone = await deleted(among: held.subtracting(samples.map(\.uuid)), of: type)
        // Nobody said where it stands, so the last there is will do, however long ago.
        var starts: [String: HealthReadings.Sample] = [:]
        for unit in Set(goals.filter(\.climb.isUnsaid).map(\.unit)) { starts[unit] = await last(kind, unit: unit, within: 365) }
        // One may have been deleted while Health was read.
        for goal in Store.goals() where goal.health == kind {
            if !gone.isEmpty { goal.forget(gone) }
            let start = goal.climb.isUnsaid ? starts[goal.unit].flatMap { HealthReadings.start($0, for: goal.climb) } : nil
            let due = HealthReadings.due(samples.map { .init(id: $0.uuid, at: $0.endDate, value: kind.value(of: $0, in: goal.unit)) },
                                         for: goal.climb, since: goal.createdAt, now: .now)
            for sample in (start.map { [$0] } ?? []) + due where !(goal.readings ?? []).contains(where: { $0.healthID == sample.id }) {
                goal.record(sample.value, at: sample.at, healthID: sample.id)
            }
        }
    }

    /// Only what Health says was deleted. One it no longer shows may be from
    /// before the days it was let to read.
    private static func deleted(among ids: Set<UUID>, of type: HKQuantityType) async -> Set<UUID> {
        guard !ids.isEmpty else { return [] }
        let query = HKAnchoredObjectQueryDescriptor(predicates: [.quantitySample(type: type, predicate: HKQuery.predicateForObjects(with: ids))], anchor: nil)
        return Set((try? await query.result(for: store))?.deletedObjects.map(\.uuid) ?? []).intersection(ids)
    }

    // MARK: - What adds up

    /// One number a day, as it stood at the end of it.
    private static func readTotal(_ kind: HealthNumber, for ids: [UUID]) async {
        for id in ids {
            guard let from = Store.goal(id)?.startsOn, let value = await (kind == .sleep ? nights(since: from) : steps(since: from)),
                  let goal = Store.goal(id), !goal.climb.isSummited else { continue }
            let today = (goal.readings ?? []).first { Calendar.current.isDateInToday($0.at) }
            // A day given by hand stays as it was given.
            guard today == nil || today?.healthID != nil && today?.value != value else {
                // Its last day may be over since.
                goal.settle()
                continue
            }
            goal.record(value, healthID: HealthReadings.totalID)
        }
    }

    /// Health counts what a watch and a phone both saw only once.
    private static func steps(since from: Date) async -> Double? {
        let all = HKSamplePredicate.quantitySample(type: HKQuantityType(.stepCount), predicate: HKQuery.predicateForSamples(withStart: from, end: nil, options: .strictStartDate))
        return try? await HKStatisticsQueryDescriptor(predicate: all, options: .cumulativeSum).result(for: store)?.sumQuantity()?.doubleValue(for: .count()).rounded()
    }

    private static func nights(since from: Date) async -> Double? {
        // The first night began the evening before.
        let evening = Calendar.current.date(byAdding: .hour, value: -HealthReadings.evening, to: from)
        let asleep = HKCategoryValueSleepAnalysis.predicateForSamples(equalTo: HKCategoryValueSleepAnalysis.allAsleepValues)
        let all = HKSamplePredicate.categorySample(
            type: HKCategoryType(.sleepAnalysis),
            predicate: NSCompoundPredicate(andPredicateWithSubpredicates: [asleep, HKQuery.predicateForSamples(withStart: evening, end: nil)])
        )
        guard let samples = try? await HKSampleQueryDescriptor(predicates: [all], sortDescriptors: []).result(for: store) else { return nil }
        return HealthReadings.night(of: samples.map { DateInterval(start: $0.startDate, end: $0.endDate) }, since: from, now: .now)
    }
}

nonisolated extension HealthNumber {
    /// Adds up, and is read as it stands, and not each time it is measured.
    var isTotal: Bool { self == .steps || self == .sleep }

    var sample: HKSampleType { quantity ?? HKCategoryType(.sleepAnalysis) }

    var quantity: HKQuantityType? {
        switch self {
        case .weight: HKQuantityType(.bodyMass)
        case .fat: HKQuantityType(.bodyFatPercentage)
        case .vo2: HKQuantityType(.vo2Max)
        case .steps: HKQuantityType(.stepCount)
        case .sleep: nil
        }
    }

    /// To the tenth, as a scale is read. Health keeps 15% as 0.15.
    func value(of sample: HKQuantitySample, in unit: String) -> Double {
        let value = switch self {
        case .weight: sample.quantity.doubleValue(for: unit == "kg" ? .gramUnit(with: .kilo) : .pound())
        case .fat: sample.quantity.doubleValue(for: .percent()) * 100
        case .vo2: sample.quantity.doubleValue(for: HKUnit(from: "ml/kg*min"))
        case .steps, .sleep: sample.quantity.doubleValue(for: .count())
        }
        return (value * 10).rounded() / 10
    }
}
