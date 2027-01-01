import SwiftUI

/// One reminder for a habit. By default it learns: after a few logs it comes half an
/// hour before the habit is usually logged, and until then at the time set. A new
/// habit gets a time from its name and the person's day (`ReminderSuggestion`).
struct HabitReminderSection: View {
    @Binding var draft: HabitDraft
    /// Other habits' titles and usual log minutes. Nil when editing, so a time
    /// already set never moves.
    let routine: [(title: String, minute: Int)]?

    @Environment(NotificationService.self) private var notifications
    @State private var pickedTime = false

    var body: some View {
        Section {
            Toggle("Remind me", isOn: $draft.reminderEnabled)
            if draft.reminderEnabled {
                if notifications.isDenied { NotificationsOffRow() }
                if let learned = learnedTime {
                    LabeledContent("Time", value: learned.label)
                } else {
                    DatePicker("Time", selection: Binding { draft.reminderTime } set: { draft.reminderTime = $0; pickedTime = true }, displayedComponents: .hourAndMinute)
                }
                if draft.frequency != .interval { ReminderDaysPicker(days: $draft.reminderWeekdays) }
                // Apple Health's logs say nothing about the person's day.
                if draft.kind != .health { Toggle("Follow when I usually log", isOn: $draft.reminderLearnsTime) }
            }
        } footer: {
            if draft.reminderEnabled, draft.kind != .health, draft.reminderLearnsTime, learnedTime == nil {
                Text("After \(ReminderTiming.minimumLogs) logs it comes \(ReminderTiming.leadMinutes) minutes before you usually log.")
            }
        }
        .onChange(of: draft.reminderEnabled) { _, isOn in
            // Asked when it is wanted, never at launch.
            if isOn, !notifications.isAuthorized { Task { await notifications.requestAuthorization() } }
            followSuggestion()
        }
        .onChange(of: suggested) { followSuggestion() }
    }

    private var learnedTime: ReminderTime? { draft.kind != .health && draft.reminderLearnsTime ? draft.learnedReminderTime : nil }

    private var suggested: ReminderTime? { routine.flatMap { ReminderSuggestion.suggest(for: draft.title, routine: $0) }?.time }

    /// Only while it is on, so that an untouched form stays clean.
    private func followSuggestion() {
        guard draft.reminderEnabled, !pickedTime, let suggested else { return }
        (draft.reminderHour, draft.reminderMinute) = (suggested.hour, suggested.minute)
    }
}
