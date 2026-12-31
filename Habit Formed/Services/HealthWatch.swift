import HealthKit
import UIKit

/// Checks off steps that Apple Health saw you do, and keeps a weight up to date.
/// It only ever reads.
enum HealthWatch {
    /// What is asked for together, once, when it is first wanted.
    enum Share: CaseIterable {
        case activity, body

        var key: String { self == .activity ? Setting.healthIsOn : Setting.healthBodyIsOn }
        var isOn: Bool { UserDefaults.standard.bool(forKey: key) }
        var types: [HKSampleType] { self == .activity ? [.workoutType(), mindful] : HealthNumber.allCases.map(\.type) }
    }

    static let store = HKHealthStore()
    private static let mindful = HKCategoryType(.mindfulSession)
    private static var queries: [HKSampleType: HKObserverQuery] = [:]
    private static var task: Task<Void, Never>?
    private static var isStale = false

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    /// At launch, so a background delivery finds its observers in place.
    static func start() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { sync() }
        }
        observe()
    }

    /// Asks. Whether reading was allowed is something Health never says.
    static func allow(_ share: Share) async {
        do {
            try await store.requestAuthorization(toShare: [], read: Set(share.types))
        } catch {
            return
        }
        UserDefaults.standard.set(true, forKey: share.key)
        observe()
        sync()
    }

    private static func observe() {
        guard isAvailable else { return }
        for type in Share.allCases.filter(\.isOn).flatMap(\.types) where queries[type] == nil {
            let query = HKObserverQuery(sampleType: type, predicate: nil) { @Sendable _, completion, _ in
                nonisolated(unsafe) let finish = completion
                Task { @MainActor in
                    sync()
                    await task?.value
                    finish()
                }
            }
            store.execute(query)
            queries[type] = query
            store.enableBackgroundDelivery(for: type, frequency: .immediate) { _, _ in }
        }
    }

    static func sync() {
        guard isAvailable, Share.allCases.contains(where: \.isOn) else { return }
        isStale = true
        guard task == nil else { return }
        task = Task {
            while isStale {
                isStale = false
                let isChecked = Share.activity.isOn ? await check() : false
                let isRead = Share.body.isOn ? await readBody() : false
                guard isChecked || isRead else { continue }
                Store.didChange()
                await AfterWrite.finish()
            }
            task = nil
        }
    }

    /// Whether anything was checked off.
    private static func check() async -> Bool {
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
        return changed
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
