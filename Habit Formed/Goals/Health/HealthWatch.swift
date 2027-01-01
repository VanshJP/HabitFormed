import HealthKit
import UIKit

/// Keeps the numbers of goals up to date from Apple Health. It only ever reads.
/// Habits that Health checks off are `HealthKitService`'s.
enum HealthWatch {
    static let store = HKHealthStore()
    private static var queries: [HKSampleType: HKObserverQuery] = [:]
    private static var task: Task<Void, Never>?
    private static var isStale = false

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }
    private static var isOn: Bool { UserDefaults.standard.bool(forKey: Setting.healthNumbersIsOn) }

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
            try await store.requestAuthorization(toShare: [], read: Set(HealthNumber.allCases.map(\.sample)))
        } catch {
            return
        }
        UserDefaults.standard.set(true, forKey: Setting.healthNumbersIsOn)
        observe()
        sync()
    }

    private static func observe() {
        guard isAvailable, isOn else { return }
        for type in HealthNumber.allCases.map(\.sample) where queries[type] == nil {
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
            // Steps come in all day long.
            store.enableBackgroundDelivery(for: type, frequency: type == HealthNumber.steps.sample ? .hourly : .immediate) { _, _ in }
        }
    }

    static func sync() {
        guard isAvailable, isOn else { return }
        isStale = true
        guard task == nil else { return }
        task = Task {
            while isStale {
                isStale = false
                if await readNumbers() { Store.didChange() }
            }
            task = nil
        }
    }
}
