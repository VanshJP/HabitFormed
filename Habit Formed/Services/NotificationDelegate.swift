import UserNotifications

/// The system calls this off the main actor. The completion handler form, so
/// it is answered on the main thread, which UIKit insists on.
nonisolated final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let info = response.notification.request.content.userInfo
        let goal = (info["goal"] as? String).flatMap(UUID.init)
        let leg = (info["leg"] as? String).flatMap(UUID.init)
        let day = info["day"] as? Date
        let isDone = response.actionIdentifier == "done"
        let typed = response.actionIdentifier == "number" ? (response as? UNTextInputNotificationResponse)?.userText : nil
        nonisolated(unsafe) let finish = completionHandler
        Task { @MainActor in
            if isDone, let goal, let leg, let day { await Reminder.check(goal: goal, leg: leg, on: day) }
            if let typed, let goal { await Reminder.record(goal: goal, typed: typed) }
            finish()
        }
    }
}
