import SwiftUI
import SwiftData

/// What the shell presents over every page: a timer opened from a
/// notification or the mini banner, and the report sheet, opened on a day's
/// card, the week's or the year's.
enum RootSheet: Identifiable {
    case timer(Habit)
    case report(Date)
    case recap(Date)
    case year(Date)

    var id: String {
        switch self {
        case .timer(let habit): return "timer-\(habit.id.uuidString)"
        case .report(let date): return "report-\(date.timeIntervalSince1970)"
        case .recap(let date): return "recap-\(date.timeIntervalSince1970)"
        case .year(let date): return "year-\(date.timeIntervalSince1970)"
        }
    }
}

struct RootView: View {
    @Environment(TimerCenter.self) private var timerCenter
    @Environment(NotificationService.self) private var notifications
    @Environment(\.modelContext) private var modelContext

    @AppStorage(AppPreferences.appCanvas) private var canvasRaw = AppCanvas.standard.rawValue
    @AppStorage(AppPreferences.glassAppearance) private var glassRaw = GlassAppearance.light.rawValue
    @AppStorage(AppPreferences.reportReminderEnabled) private var reportReminderOn = false
    @AppStorage(AppPreferences.reportReminderHour) private var reportReminderHour = 21
    @AppStorage(AppPreferences.reportReminderMinute) private var reportReminderMinute = 0
    @AppStorage(AppPreferences.recapReminderEnabled) private var recapReminderOn = false

    @State private var sheet: RootSheet?
    /// The light a landscape is shown in.
    @State private var dayPart: DayPart = .now
    /// The mini banner the full timer zooms out of.
    @Namespace private var timerZoom
    /// The banner's height, which pages clear (`timerBannerHeight`).
    @State private var bannerHeight: CGFloat = 0

    var body: some View {
        // One stack, no tab bar: Today and the year are one root page with
        // its own dock; habits, History and Settings are pushed over it. The
        // canvas is painted inside the stack: SwiftUI hosts navigation
        // content in an opaque view, so a background behind it would never
        // show.
        NavigationStack {
            HomeView(
                onShareReport: { date in openReport(for: date) },
                onShareWeek: { openRecap() },
                onShareYear: openYear
            )
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(.white)
        .environment(\.timerBannerHeight, timerCenter.isActive ? bannerHeight : 0)
        .overlay(alignment: .bottom) {
            if timerCenter.isActive {
                MiniTimerBanner {
                    if let habit = lookupActiveTimerHabit() {
                        Haptics.medium()
                        sheet = .timer(habit)
                    }
                }
                .zoomSource("timer", in: timerZoom)
                .padding(.horizontal, AppLayout.pageHorizontal)
                .padding(.bottom, 8)
                .readableColumn()
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bannerHeight = $0 }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .motion(AppMotion.settle, value: timerCenter.isActive)
        .sheet(item: $sheet) { item in
            switch item {
            case .timer(let habit):
                TimerView(habit: habit)
                    .navigationTransition(.zoom(sourceID: "timer", in: timerZoom))
            case .report(let date):
                ReportSheet(day: date)
            case .recap(let date):
                ReportSheet(day: date, scope: .week)
            case .year(let date):
                ReportSheet(day: date, scope: .year)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .habitOpenTimerFromNotification)) { note in
            guard let habitID = note.userInfo?["habitID"] as? UUID,
                  let habit = lookupHabit(id: habitID) else { return }
            Haptics.medium()
            sheet = .timer(habit)
        }
        .onReceive(NotificationCenter.default.publisher(for: .habitOpenReportFromNotification)) { _ in
            NotificationRouter.pendingRoute = nil
            openReport(for: Date())
        }
        .onOpenURL { url in
            guard url.scheme == WidgetLink.scheme else { return }
            if url.host() == WidgetLink.reportHost {
                openReport(for: Date())
            } else if url.host() == WidgetLink.recapHost {
                openRecap()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .habitOpenRecapFromNotification)) { _ in
            NotificationRouter.pendingRoute = nil
            openRecap()
        }
        .task {
            // A reminder tapped on a cold launch, before onReceive listened.
            if let route = NotificationRouter.pendingRoute {
                NotificationRouter.pendingRoute = nil
                if route == .habitOpenRecapFromNotification {
                    openRecap()
                } else {
                    openReport(for: Date())
                }
            }

            // Re-anchors the repeating report nudge after a reinstall or a
            // permission change made in iOS Settings.
            if reportReminderOn {
                await notifications.syncReportReminder(
                    enabled: true,
                    hour: reportReminderHour,
                    minute: reportReminderMinute
                )
            }
            if recapReminderOn {
                await notifications.syncRecapReminder(enabled: true)
            }
        }
        .environment(\.glassAppearance, GlassAppearance(rawValue: glassRaw) ?? .light)
        .environment(\.appCanvas, AppCanvas(rawValue: canvasRaw) ?? .standard)
        .environment(\.dayPart, dayPart)
        .task { await followTheLight() }
        .preferredColorScheme(.dark)
    }

    /// Sleeps until each change of light. The clock runs on while the app is
    /// away, so coming back late wakes it at once.
    private func followTheLight() async {
        while !Task.isCancelled {
            dayPart = .now
            let wait = DayPart.nextChange().timeIntervalSinceNow
            try? await Task.sleep(for: .seconds(max(wait, 1)), clock: .continuous)
        }
    }

    private func openReport(for date: Date) {
        Haptics.medium()
        sheet = .report(date.startOfDay)
    }

    private func openRecap() {
        Haptics.medium()
        sheet = .recap(Date().startOfDay)
    }

    /// This year's goals as of today, a past year's as it ended, and next
    /// year's as it is planned.
    private func openYear(_ year: Int) {
        Haptics.medium()
        let bounds = GoalMath.yearInterval(year)
        sheet = .year(min(max(Date().startOfDay, bounds.start), bounds.end.previousDayStart))
    }

    private func lookupHabit(id: UUID) -> Habit? {
        let descriptor = FetchDescriptor<Habit>(predicate: #Predicate { $0.id == id })
        return try? modelContext.fetch(descriptor).first
    }

    private func lookupActiveTimerHabit() -> Habit? {
        guard let id = timerCenter.habitID else { return nil }
        return lookupHabit(id: id)
    }
}

// MARK: - Mini Timer Banner

/// The running timer, floating over every page: its ring, name and time. Tap
/// to open the full timer.
private struct MiniTimerBanner: View {
    @Environment(TimerCenter.self) private var center
    @Environment(\.glassAppearance) private var glassAppearance
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            TimelineView(.animation) { context in
                let interval = center.remainingInterval(at: context.date)
                let progress = center.progress(at: context.date)
                let displaySeconds = max(0, Int(interval.rounded(.up)))
                let isFinished = center.endDate != nil && interval <= 0

                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .stroke(AppColors.meterTrack, lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: CGFloat(progress))
                            .stroke(center.habitColor.glyphTone, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        let glyph = center.isRunning ? "waveform" : (isFinished ? "checkmark" : "pause.fill")
                        Image(systemName: glyph)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .symbolEffect(.variableColor.iterative, isActive: center.isRunning)
                            .symbolSwap(glyph)
                    }
                    .frame(width: 34, height: 34)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(center.habitTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(stateLabel(isFinished: isFinished))
                            .eyebrowStyle()
                    }

                    Spacer()

                    Text(formatted(displaySeconds))
                        .font(.statValue)
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: true))
                        .motion(AppMotion.snap, value: displaySeconds)

                    Image(systemName: "chevron.up")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
                .glassEffect(
                    .regular.tint(AppColors.glassTint(AppColors.featuredTint(center.habitColor), on: glassAppearance)).interactive(),
                    in: .capsule
                )
                .shadow(color: .black.opacity(0.25), radius: 10, y: 5)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(center.habitTitle) timer")
        .accessibilityHint("Opens the timer")
    }

    private func stateLabel(isFinished: Bool) -> String {
        if isFinished { return "Tap to log" }
        if center.isRunning { return "Running" }
        return "Paused"
    }

    private func formatted(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

#Preview {
    let notifications = NotificationService()
    return RootView()
        .modelContainer(for: [Habit.self, HabitCompletion.self, YearGoal.self, GoalEntry.self], inMemory: true)
        .environment(HealthKitService())
        .environment(notifications)
        .environment(TimerCenter(notifications: notifications))
        .environment(DayTracker())
}
