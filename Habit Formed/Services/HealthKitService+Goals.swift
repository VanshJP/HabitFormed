import Foundation
import HealthKit
import SwiftData

/// Apple Health sync for yearly goals: latest VO2 Max and body fat readings,
/// plus year-to-date step totals, distance, and nightly sleep averages.
extension HealthKitService {

    /// Asks Apple Health only for the types active goals actually use.
    func requestGoalAuthorization(for sources: Set<GoalHealthSource>) async {
        guard isAvailable else { return }
        let types = Set(sources.compactMap { goalSampleType(for: $0) as HKObjectType? })
        guard !types.isEmpty else { return }
        try? await store.requestAuthorization(toShare: [], read: types)
    }

    /// Reads Apple Health for every goal it knows the number of. A year's
    /// total or average replaces the last one; a reading (VO2 max, body fat)
    /// is logged when it is newer than the latest log, so one typed by hand
    /// is never overwritten.
    func syncHealthKitGoals(in context: ModelContext) async {
        guard isAvailable else { return }
        let descriptor = FetchDescriptor<YearGoal>(predicate: #Predicate { $0.healthSourceRaw != "none" })
        let now = Date()
        for goal in (try? context.fetch(descriptor)) ?? [] {
            guard now < GoalMath.yearInterval(goal.year).end.adding(days: 7),
                  let reading = await goalReading(for: goal.healthSource, year: goal.year, now: now),
                  !goal.isDeleted else { continue }
            if goal.healthSource.isYearTotal {
                if abs(goal.healthValue - reading.value) > 0.001 { goal.healthValue = reading.value }
            } else if reading.date > (goal.logs.first?.date ?? .distantPast), reading.value != goal.logs.first?.value {
                context.insert(GoalEntry(value: reading.value, date: reading.date, fromHealth: true, goal: goal))
            }
        }
        if context.hasChanges { try? context.save() }
    }

    /// Reads one HealthKit value and its sample date for a yearly goal source.
    func goalReading(for source: GoalHealthSource, year: Int, now: Date = Date()) async -> (value: Double, date: Date)? {
        guard isAvailable else { return nil }
        let bounds = GoalMath.yearInterval(year)

        switch source {
        case .none:
            return nil

        case .vo2Max:
            guard let type = HKQuantityType.quantityType(forIdentifier: .vo2Max) else { return nil }
            let unit = HKUnit.literUnit(with: .milli)
                .unitDivided(by: HKUnit.gramUnit(with: .kilo).unitMultiplied(by: .minute()))
            return await latestQuantity(type: type, unit: unit)

        case .bodyFatPercentage:
            guard let type = HKQuantityType.quantityType(forIdentifier: .bodyFatPercentage) else { return nil }
            guard let sample = await latestQuantity(type: type, unit: .percent()) else { return nil }
            return (sample.value * 100, sample.date)

        case .ytdSteps:
            guard now >= bounds.start else { return nil }
            guard let type = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return nil }
            let end = min(now, bounds.end)
            return await sumQuantity(type: type, unit: .count(), start: bounds.start, end: end).map { ($0, end) }

        case .ytdDistanceKm:
            guard now >= bounds.start else { return nil }
            guard let type = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning) else { return nil }
            let end = min(now, bounds.end)
            let meters = await sumQuantity(type: type, unit: .meter(), start: bounds.start, end: end)
            return meters.map { ($0 / 1000, end) }

        case .ytdAvgSleep:
            guard now >= bounds.start else { return nil }
            guard let type = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else { return nil }
            let end = min(now, bounds.end)
            guard let spans = await asleepSpans(type: type, start: bounds.start, end: end), !spans.isEmpty else {
                return nil
            }
            return Self.averageNightlySleepHours(from: spans).map { ($0, end) }
        }
    }

    // MARK: - Helpers

    private func goalSampleType(for source: GoalHealthSource) -> HKSampleType? {
        switch source {
        case .none:              return nil
        case .vo2Max:            return HKQuantityType.quantityType(forIdentifier: .vo2Max)
        case .bodyFatPercentage: return HKQuantityType.quantityType(forIdentifier: .bodyFatPercentage)
        case .ytdSteps:          return HKQuantityType.quantityType(forIdentifier: .stepCount)
        case .ytdAvgSleep:       return HKCategoryType.categoryType(forIdentifier: .sleepAnalysis)
        case .ytdDistanceKm:     return HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
        }
    }

    private func latestQuantity(type: HKQuantityType, unit: HKUnit) async -> (value: Double, date: Date)? {
        await withCheckedContinuation { cont in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                guard error == nil, let sample = samples?.first as? HKQuantitySample else {
                    cont.resume(returning: nil)
                    return
                }
                cont.resume(returning: (sample.quantity.doubleValue(for: unit), sample.endDate))
            }
            store.execute(query)
        }
    }

    /// Groups asleep spans by wake-up morning and averages total sleep hours
    /// across recorded nights (ignoring sub-hour stray naps).
    nonisolated static func averageNightlySleepHours(from spans: [DateInterval]) -> Double? {
        let calendar = Calendar.current
        var byDay: [Date: TimeInterval] = [:]
        for span in spans {
            let wakeDay = calendar.startOfDay(for: span.end)
            byDay[wakeDay, default: 0] += span.duration
        }
        let nights = byDay.values.map { $0 / 3600 }.filter { $0 >= 1.5 }
        guard !nights.isEmpty else { return nil }
        return nights.reduce(0, +) / Double(nights.count)
    }
}
