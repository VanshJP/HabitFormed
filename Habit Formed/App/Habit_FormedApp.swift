import SwiftData
import SwiftUI
import UserNotifications

@main
struct Habit_FormedApp: App {
    @State private var health = HealthKitService()
    @State private var notifications: NotificationService
    @State private var timer: TimerCenter
    @State private var dayTracker = DayTracker()
    @State private var router: NotificationRouter

    /// Before any window, since the widget, Siri, a reminder and Apple Health can
    /// all start the app with none.
    init() {
        let notifications = NotificationService(), router = NotificationRouter()
        _notifications = State(initialValue: notifications)
        _router = State(initialValue: router)
        _timer = State(initialValue: TimerCenter(notifications: notifications))
        UNUserNotificationCenter.current().delegate = router
        notifications.registerCategories()
        router.modelContainer = HabitStore.container
        LogHabitIntent.writeInApp = { await HabitLifecycle.writeWidgetLogs(in: HabitStore.context) }
        AfterWrite.finish = { await HabitStore.refresh() }
        #if DEBUG
        HeardDebug.run()
        if Demo.name == "sheet" { Preload.show() }
        WorkoutWatch.showDemo()
        #endif
        guard !Demo.isOn, !Demo.isTesting else { return }
        Preload.run()
        Store.afterChange = AppShortcuts.goalsChanged
        AppShortcuts.goalsChanged()
        HealthWatch.start()
        WorkoutWatch.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(health)
                .environment(notifications)
                .environment(timer)
                .environment(dayTracker)
        }
        .modelContainer(HabitStore.container)
    }
}
