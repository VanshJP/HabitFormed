import HealthKit
import UIKit

/// Checks off steps that Apple Health saw you do. It only ever reads.
enum HealthWatch {
    private static let store = HKHealthStore()
    private static let mindful = HKCategoryType(.mindfulSession)
    private static var types: [HKSampleType] { [.workoutType(), mindful] }
    private static var queries: [HKObserverQuery] = []
    private static var task: Task<Void, Never>?
    private static var isStale = false

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    private static var isOn: Bool { UserDefaults.standard.bool(forKey: Setting.healthIsOn) }

    /// At launch, so a background delivery finds its observers in place.
    static func start() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { sync() }
        }
        observe()
    }

    /// Asks. Whether reading was allowed is something Health never says.
    static func allow() async {
        do {
            try await store.requestAuthorization(toShare: [], read: Set(types))
        } catch {
            return
        }
        UserDefaults.standard.set(true, forKey: Setting.healthIsOn)
        observe()
        sync()
    }

    private static func observe() {
        guard isAvailable, isOn, queries.isEmpty else { return }
        for type in types {
            let query = HKObserverQuery(sampleType: type, predicate: nil) { @Sendable _, completion, _ in
                nonisolated(unsafe) let finish = completion
                Task { @MainActor in
                    sync()
                    await task?.value
                    finish()
                }
            }
            store.execute(query)
            queries.append(query)
            store.enableBackgroundDelivery(for: type, frequency: .immediate) { _, _ in }
        }
    }

    static func sync() {
        guard isAvailable, isOn else { return }
        isStale = true
        guard task == nil else { return }
        task = Task {
            while isStale {
                isStale = false
                await check()
            }
            task = nil
        }
    }

    private static func check() async {
        let now = Date.now
        let calendar = Calendar.current
        let from = calendar.date(byAdding: .day, value: 1 - HealthMatch.days, to: calendar.startOfDay(for: now))
        let recent = HKQuery.predicateForSamples(withStart: from, end: nil)
        // Health cannot be read while the phone is locked; the next call does.
        let workouts = (try? await HKSampleQueryDescriptor(predicates: [.workout(recent)], sortDescriptors: []).result(for: store)) ?? []
        let sessions = (try? await HKSampleQueryDescriptor(
            predicates: [.categorySample(type: mindful, predicate: recent)], sortDescriptors: []
        ).result(for: store)) ?? []

        let activities = workouts.flatMap { workout in
            kinds(of: workout.workoutActivityType).map { HealthMatch.Activity(kind: $0, end: workout.endDate) }
        } + sessions.map { HealthMatch.Activity(kind: .mindful, end: $0.endDate) }

        let goals = Store.goals()
        let checks = HealthMatch.checks(for: activities, in: goals.map(\.climb), takenBack: TakenBack.all, now: now)
        var changed = false
        for check in checks {
            guard let goal = goals.first(where: { $0.id == check.goalID }) else { continue }
            if goal.check(check.legID, on: check.day, at: check.at, fromHealth: true) { changed = true }
        }
        guard changed else { return }
        Store.didChange()
        await AfterWrite.finish()
    }

    /// A hike is a walk too.
    nonisolated static func kinds(of type: HKWorkoutActivityType) -> [HealthKind] {
        switch type {
        case .running, .wheelchairRunPace: [.run]
        case .walking, .wheelchairWalkPace: [.walk]
        case .hiking: [.hike, .walk]
        case .cycling, .handCycling: [.ride]
        case .swimming: [.swim]
        case .traditionalStrengthTraining, .functionalStrengthTraining, .coreTraining: [.strength]
        case .yoga: [.yoga]
        default: []
        }
    }
}
