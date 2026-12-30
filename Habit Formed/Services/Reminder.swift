import UIKit
import UserNotifications

/// The one notification: today's steps, at a time you picked.
enum Reminder {
    static let category = "day.one"
    static let doneAction = "done"
    static let numberCategory = "day.number"
    static let numberAction = "number"
    static let defaultMinute = 8 * 60

    private static let delegate = NotificationDelegate()
    /// When the last one planned for its own day fires, or fired.
    private static let nextKey = "reminder.next"
    private static var task: Task<Void, Never>?
    private static var isStale = false

    static func start() {
        let center = UNUserNotificationCenter.current()
        center.delegate = delegate
        let done = UNNotificationAction(identifier: doneAction, title: "Done")
        let number = UNTextInputNotificationAction(identifier: numberAction, title: "Enter it", options: [],
                                                   textInputButtonTitle: "Log", textInputPlaceholder: "Number")
        center.setNotificationCategories([
            UNNotificationCategory(identifier: category, actions: [done], intentIdentifiers: []),
            UNNotificationCategory(identifier: numberCategory, actions: [number], intentIdentifiers: []),
        ])
        AfterWrite.finish = { await task?.value }
        let moments = [UIApplication.didBecomeActiveNotification, UIApplication.significantTimeChangeNotification, .NSCalendarDayChanged]
        for name in moments {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { rebuild() }
            }
        }
        rebuild()
    }

    /// Replaces what is waiting with the coming days. Calls made while one is
    /// running fold into a single further pass.
    static func rebuild() {
        isStale = true
        guard task == nil else { return }
        task = Task {
            while isStale {
                isStale = false
                await schedule()
            }
            task = nil
        }
    }

    static var minute: Int {
        let defaults = UserDefaults.standard
        return defaults.object(forKey: Setting.reminderMinute) == nil ? defaultMinute : defaults.integer(forKey: Setting.reminderMinute)
    }

    private static func schedule() async {
        let center = UNUserNotificationCenter.current()
        let defaults = UserDefaults.standard
        let status = await center.notificationSettings().authorizationStatus
        center.removeAllPendingNotificationRequests()
        guard defaults.bool(forKey: Setting.reminderIsOn), status == .authorized || status == .provisional else { return }

        let now = Date.now
        let climbs = Store.goals().map(\.climb)
        // Nothing left of today: what already arrived has been answered.
        if !climbs.asks(on: now).contains(where: { !$0.isDone }) {
            center.removeDeliveredNotifications(withIdentifiers: [ReminderPlan.id(of: now)])
        }
        let last = defaults.object(forKey: nextKey) as? Date
        let sentToday = last.map { Calendar.current.isDate($0, inSameDayAs: now) && $0 <= now } ?? false
        let minute = minute
        // Weeks of days across a year of goals, so not while a mountain moves.
        let plans = await Task.detached { ReminderPlan.ahead(for: climbs, minute: minute, now: now, sentToday: sentToday) }.value
        if !sentToday {
            defaults.set(plans.first { Calendar.current.isDate($0.fireDate, inSameDayAs: now) }?.fireDate, forKey: nextKey)
        }
        for plan in plans { try? await center.add(request(for: plan)) }
    }

    private static func request(for plan: ReminderPlan) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = plan.body
        content.sound = .default
        if let target = plan.target {
            content.categoryIdentifier = category
            content.userInfo = ["goal": target.goalID.uuidString, "leg": target.legID.uuidString, "day": plan.fireDate]
        }
        if let goalID = plan.number {
            content.subtitle = plan.subtitle
            content.categoryIdentifier = numberCategory
            content.userInfo = ["goal": goalID.uuidString]
        }
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: plan.fireDate)
        return UNNotificationRequest(identifier: plan.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
    }

    /// A number typed into the notification, with no window open.
    static func record(goal goalID: UUID, typed: String) async {
        guard let value = Spoken.value(in: typed), value >= 0, value.isFinite else { return }
        let day = Calendar.current.startOfDay(for: .now)
        guard Logbook.apply([.init(goalID: goalID, what: .reading(value), words: typed, day: day)]) != nil else { return }
        await AfterWrite.finish()
    }

    /// "Done" on the notification, with no window open.
    static func check(goal goalID: UUID, leg: UUID, on day: Date) async {
        // Already taken that day, so "Done" has nothing to add.
        guard let goal = Store.goal(goalID), !(goal.steps ?? []).contains(where: { $0.legID == leg && $0.dayKey == DayKey.key(day) }),
              Logbook.apply([.init(goalID: goalID, what: .step(legID: leg, count: 1, amount: nil), words: "", day: Calendar.current.startOfDay(for: day))]) != nil
        else { return }
        await AfterWrite.finish()
    }
}
