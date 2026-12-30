import SwiftUI
import UserNotifications

/// A wheel, and one button that says what it will do.
struct ReminderSheet: View {
    @AppStorage(Setting.reminderIsOn) private var isOn = false
    @AppStorage(Setting.reminderMinute) private var saved = Reminder.defaultMinute
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var minute = Reminder.minute
    @State private var isDenied = false

    var body: some View {
        VStack(spacing: 8) {
            if isDenied {
                Spacer()
                Text("Notifications are off").font(.face(.title))
                Text("Turn them on in Settings to get a reminder")
                    .font(.face(.small)).multilineTextAlignment(.center)
                Spacer()
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.solid)
            } else {
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxHeight: .infinity)
                Button(action: turnOn) {
                    Text("Remind me at \(Self.time(minute))")
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(minute)))
                        .motion(Motion.quick, value: minute)
                }
                .buttonStyle(.solid)
            }
            if isOn {
                Button("Turn off") {
                    isOn = false
                    Haptics.tick()
                    Reminder.rebuild()
                    dismiss()
                }
                .buttonStyle(.words)
            }
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 24)
        .padding(.bottom, 8)
        .frame(maxWidth: Metrics.column)
        .presentationDetents([.height(380)])
        .presentationDragIndicator(.visible)
        .modifier(SheetGround())
        .panel()
        .task(id: phase) { await look() }
    }

    static func time(_ minute: Int) -> String {
        date(minute).formatted(date: .omitted, time: .shortened)
    }

    private static func date(_ minute: Int) -> Date {
        Calendar.current.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: .now) ?? .now
    }

    private var time: Binding<Date> {
        Binding(get: { Self.date(minute) }, set: {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
            minute = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        })
    }

    private func look() async {
        isDenied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    private func turnOn() {
        Task {
            guard (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) == true else {
                await look()
                return
            }
            saved = minute
            isOn = true
            Haptics.press()
            Reminder.rebuild()
            dismiss()
        }
    }
}
