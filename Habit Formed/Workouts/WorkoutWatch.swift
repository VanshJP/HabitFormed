import HealthKit
import UIKit

/// Logs habits from the workouts in Apple Health, from a watch or any app that writes
/// them there. It only ever reads.
enum WorkoutWatch {
    private static var query: HKObserverQuery?
    private static var task: Task<Void, Never>?
    private static var isStale = false

    /// How far back it looks, in days. A watch may be a while in sending one.
    private static let window = 60

    private static var isOn: Bool { HealthWatch.isAvailable && !Demo.isOn && !Demo.isTesting && UserDefaults.standard.bool(forKey: Setting.workoutsAreOn) }

    /// At launch, so a background delivery finds its observer in place.
    static func start() {
        NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in
            MainActor.assumeIsolated { sync() }
        }
        observe()
    }

    /// Once Health was asked. Whether it may be read is something Health never says.
    static func begin() {
        UserDefaults.standard.set(true, forKey: Setting.workoutsAreOn)
        observe()
        sync()
    }

    private static func observe() {
        guard isOn, query == nil else { return }
        let type = HKObjectType.workoutType()
        let observer = HKObserverQuery(sampleType: type, predicate: nil) { @Sendable _, completion, error in
            nonisolated(unsafe) let finish = completion
            Task { @MainActor in
                // One that failed is over, and is made again the next time the app is opened.
                if error == nil { sync(); await task?.value } else { query = nil }
                finish()
            }
        }
        HealthWatch.store.execute(observer)
        query = observer
        // There are a few a day at most.
        HealthWatch.store.enableBackgroundDelivery(for: type, frequency: .immediate) { _, _ in }
    }

    static func sync() {
        guard isOn else { return }
        observe()
        isStale = true
        guard task == nil else { return }
        task = Task {
            while isStale {
                isStale = false
                if await read() { await HabitStore.refresh() }
            }
            task = nil
        }
    }

    /// Whether any habit changed.
    private static func read() async -> Bool {
        let sinces = HabitStore.habits().filter { $0.workouts != nil }.compactMap(\.workoutsSince)
        guard let first = sinces.min() else { return false }
        let from = max(first, Date.now.startOfDay.adding(days: -window))
        let inTime = HKQuery.predicateForSamples(withStart: from, end: nil, options: .strictStartDate)
        // Health cannot be read while the phone is locked; the next call does.
        guard let found = try? await HKSampleQueryDescriptor(predicates: [.workout(inTime)], sortDescriptors: []).result(for: HealthWatch.store) else { return false }
        let workouts = found.map(Workout.init)
        let held = Set(HabitStore.habits().flatMap { $0.completions ?? [] }.filter { $0.date >= from }.compactMap(\.workoutID))
        let deleted = await deleted(among: held.subtracting(workouts.map(\.id)))
        return take(workouts, deleted: deleted)
    }

    /// All at once, so that two readings never both write the same one.
    @discardableResult
    static func take(_ workouts: [Workout], deleted: Set<UUID> = []) -> Bool {
        HabitStore.habits().reduce(false) { changed, habit in habit.take(workouts, deleted: deleted, in: HabitStore.context) || changed }
    }

    /// Only what Health says was deleted. One it no longer shows may be one it may not.
    private static func deleted(among ids: Set<UUID>) async -> Set<UUID> {
        guard !ids.isEmpty else { return [] }
        let query = HKAnchoredObjectQueryDescriptor(predicates: [.workout(HKQuery.predicateForObjects(with: ids))], anchor: nil)
        return Set((try? await query.result(for: HealthWatch.store))?.deletedObjects.map(\.uuid) ?? []).intersection(ids)
    }
}

private nonisolated extension Workout {
    init(_ workout: HKWorkout) {
        self.init(id: workout.uuid, kind: WorkoutKind(workout.workoutActivityType), start: workout.startDate, end: workout.endDate, minutes: workout.duration / 60)
    }
}
