import SwiftData
import SwiftUI

/// What can open over every page.
enum RootSheet: Identifiable {
    case timer(Habit)
    case report(Date, ReportScope)

    var id: String {
        switch self {
        case .timer(let habit): "timer-\(habit.id)"
        case .report(let day, let scope): "report-\(scope)-\(day.timeIntervalSince1970)"
        }
    }
}

struct RootView: View {
    @Environment(TimerCenter.self) private var timer
    @Environment(NotificationService.self) private var notifications
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppPreferences.reportReminderEnabled) private var reportReminderOn = false
    @AppStorage(AppPreferences.reportReminderHour) private var reportReminderHour = 21
    @AppStorage(AppPreferences.reportReminderMinute) private var reportReminderMinute = 0
    @AppStorage(AppPreferences.recapReminderEnabled) private var recapReminderOn = false

    @State private var notices = Notices()
    @State private var logger = VoiceLogger()
    @State private var sheet: RootSheet?

    var body: some View {
        if HabitStore.isBroken {
            ContentUnavailableView("Your habits could not be opened", systemImage: "exclamationmark.triangle", description: Text("Nothing was deleted. Close the app and open it again."))
        } else {
            pages
        }
    }

    private var pages: some View {
        NavigationStack {
            MainView(openReport: { sheet = .report($0.startOfDay, $1) })
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if timer.isActive {
                TimerBanner { lookup(timer.habitID).map { sheet = .timer($0) } }
                    .padding(.horizontal, AppLayout.margin)
                    .padding(.bottom, 8)
                    .readableColumn()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .motion(AppMotion.settle, value: timer.isActive)
        .environment(notices)
        .environment(logger)
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .timer(let habit): TimerView(habit: habit)
            case .report(let day, let scope): ReportSheet(day: day, scope: scope)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .habitOpenTimerFromNotification)) { note in
            lookup(note.userInfo?["habitID"] as? UUID).map { sheet = .timer($0) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .habitOpenReportFromNotification)) { _ in route(.day) }
        .onReceive(NotificationCenter.default.publisher(for: .habitOpenRecapFromNotification)) { _ in route(.week) }
        .onOpenURL { url in
            guard url.scheme == WidgetLink.scheme else { return }
            if url.host() == WidgetLink.reportHost { route(.day) } else if url.host() == WidgetLink.recapHost { route(.week) }
        }
        .task {
            // A reminder tapped while the app was closed came before anyone listened.
            if let waiting = NotificationRouter.pendingRoute { route(waiting == .habitOpenRecapFromNotification ? .week : .day) }
            if reportReminderOn { await notifications.syncReportReminder(enabled: true, hour: reportReminderHour, minute: reportReminderMinute) }
            if recapReminderOn { await notifications.syncRecapReminder(enabled: true) }
        }
    }

    private func route(_ scope: ReportScope) {
        NotificationRouter.pendingRoute = nil
        sheet = .report(Date().startOfDay, scope)
    }

    private func lookup(_ id: UUID?) -> Habit? {
        guard let id else { return nil }
        return try? modelContext.fetch(FetchDescriptor<Habit>(predicate: #Predicate { $0.id == id })).first
    }
}
