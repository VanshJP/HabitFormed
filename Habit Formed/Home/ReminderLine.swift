import SwiftUI
import UserNotifications

/// The reminder, told as a fact at the foot of Home. Tap it to change it.
struct ReminderLine: View {
    @AppStorage(Setting.reminderIsOn) private var isOn = false
    @AppStorage(Setting.reminderMinute) private var minute = Reminder.defaultMinute
    @Environment(\.scenePhase) private var phase
    @State private var isBlocked = false
    @State private var isChanging = false

    var body: some View {
        Button(isOn && !isBlocked ? "Reminder at \(ReminderSheet.time(minute))" : "Remind me each day") { isChanging = true }
            .buttonStyle(.words)
            .task(id: phase) { await look() }
            .sheet(isPresented: $isChanging, onDismiss: { Task { await look() } }) { ReminderSheet() }
    }

    private func look() async {
        isBlocked = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus != .authorized
    }
}
