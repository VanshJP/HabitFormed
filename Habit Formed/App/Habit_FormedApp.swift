import SwiftData
import SwiftUI

@main
struct Habit_FormedApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(Store.container)
    }
}

/// Up before any window, since a check from the widget or the reminder, and
/// Apple Health, can start the app with none.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        #if DEBUG
        HeardDebug.run()
        #endif
        CheckStepIntent.write = { goal, leg, done in
            let today = Calendar.current.startOfDay(for: .now)
            if done {
                _ = Logbook.apply([.init(goalID: goal, what: .step(legID: leg, count: 1, amount: nil), words: "", day: today)])
            } else {
                Logbook.uncheck(goal, leg: leg)
            }
        }
        guard !Demo.isOn else { return true }
        Store.afterChange = {
            Reminder.rebuild()
            GoalShortcuts.goalsChanged()
        }
        GoalShortcuts.goalsChanged()
        Reminder.start()
        HealthWatch.start()
        return true
    }
}
