import SwiftData
import SwiftUI

/// How Today looks and sounds, and the report's name and reminders.
struct SettingsView: View {
    @Environment(NotificationService.self) private var notifications

    @AppStorage(AppPreferences.logSound) private var logSound = true
    @AppStorage(AppPreferences.todayLayout) private var layoutRaw = TodayLayout.tiles.rawValue
    @AppStorage(AppPreferences.reporterName) private var name = ""
    @AppStorage(AppPreferences.reportReminderEnabled) private var reminderOn = false
    @AppStorage(AppPreferences.reportReminderHour) private var reminderHour = 21
    @AppStorage(AppPreferences.reportReminderMinute) private var reminderMinute = 0
    @AppStorage(AppPreferences.recapReminderEnabled) private var recapOn = false
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)]) private var habits: [Habit]
    @State private var isArranging = false

    var body: some View {
        Form {
            Section("Background") { BackdropPicker() }
            Section("Today") {
                Picker("Layout", selection: $layoutRaw) {
                    ForEach(TodayLayout.allCases) { Text($0.title).tag($0.rawValue) }
                }
                Button("Arrange habits") { isArranging = true }.foregroundStyle(.primary)
                Toggle("Sound when you log", isOn: $logSound)
            }
            Section {
                TextField("Your name", text: $name).textContentType(.givenName)
                Toggle("Daily reminder", isOn: $reminderOn)
                if reminderOn { DatePicker("Time", selection: reminderTime, displayedComponents: .hourAndMinute) }
                Toggle("Weekly recap, Sundays at 7", isOn: $recapOn)
                if reminderOn || recapOn, notifications.isDenied { NotificationsOffRow() }
            } header: {
                Text("Report")
            } footer: {
                Text("Your name is on the cards you send to friends.")
            }
            Section {
                LabeledContent("Siri", value: "\u{201C}Tell Habit Formed\u{201D}")
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isArranging) { ArrangeHabitsSheet() }
        .onChange(of: reminderOn) { _, isOn in
            // It starts just after the day usually wraps up.
            if isOn, let time = usualDayEnd { (reminderHour, reminderMinute) = (time.hour, time.minute) }
            syncReminder()
        }
        .onChange(of: reminderHour) { syncReminder() }
        .onChange(of: reminderMinute) { syncReminder() }
        .onChange(of: recapOn) { Task { await notifications.syncRecapReminder(enabled: recapOn) } }
    }

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderHour, minute: reminderMinute, second: 0, of: Date()) ?? Date()
        } set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            (reminderHour, reminderMinute) = (parts.hour ?? 21, parts.minute ?? 0)
        }
    }

    /// A little after the day's last log, going by those made on their own day.
    private var usualDayEnd: ReminderTime? {
        var last: [Date: Date] = [:]
        for habit in habits where habit.trackKind != .health {
            for log in habit.completions ?? [] where log.loggedAt.isSameDay(as: log.date) { last[log.date] = max(last[log.date] ?? log.loggedAt, log.loggedAt) }
        }
        return ReminderTiming.typicalMinute(of: last.values.sorted(by: >)).map { ReminderTiming.reminder(afterTypical: $0) }
    }

    private func syncReminder() {
        Task { await notifications.syncReportReminder(enabled: reminderOn, hour: reminderHour, minute: reminderMinute) }
    }
}
