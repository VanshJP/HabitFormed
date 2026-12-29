import AppIntents
import SwiftUI
import SwiftData

/// Today, one of the two home pages: the day (yesterday, the calendar and
/// History are behind it) with its progress under it, then any goal whose day
/// is this week, and the habits as tiles or rows, each filled with its color
/// once done.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(HealthKitService.self) private var health
    @Environment(NotificationService.self) private var notifications
    @Environment(TimerCenter.self) private var timerCenter
    @Environment(DayTracker.self) private var dayTracker

    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)])
    private var habits: [Habit]

    @Binding var selectedDate: Date
    let goals: [YearGoal]
    /// Off while Goals is showing.
    var isShown = true
    /// While things are being added Health waits, then asks once for all of
    /// them.
    var isAdding = false
    /// Opens the add box with words already in it.
    let onStart: (String) -> Void
    let onOpenGoals: (YearGoal) -> Void
    var onShareReport: (Date) -> Void = { _ in }
    var onShareWeek: () -> Void = {}

    @State private var openHabit: Habit?
    @State private var showHistory = false
    @State private var editingHabit: Habit?
    @State private var timerHabit: Habit?
    @State private var pendingDelete: Habit?
    @State private var pendingStop: Habit?
    @State private var showDatePicker = false
    @State private var showArrange = false
    @State private var undo: UndoLog?
    @State private var celebration = 0

    @AppStorage(AppPreferences.todayLayout) private var layoutRaw = TodayLayout.tiles.rawValue

    /// The Health types today's habits read, so Health is only ever asked
    /// for those.
    private var healthSources: Set<HealthKitSource> {
        Set(habits.map(\.source).filter { $0 != .none })
    }

    private var goalSources: Set<GoalHealthSource> {
        Set(goals.map(\.healthSource).filter { $0 != .none })
    }

    /// What Health is asked for, and whether to hold off.
    private struct HealthNeeds: Equatable {
        let habits: Set<HealthKitSource>
        let goals: Set<GoalHealthSource>
        let isWaiting: Bool
    }

    private var isViewingToday: Bool {
        // Against `dayTracker.today` so a midnight rollover flips this.
        selectedDate.isSameDay(as: dayTracker.today)
    }

    var body: some View {
        // Re-render when the calendar day rolls over so today's state
        // (header counter, tile state) reflects reality at midnight.
        let _ = dayTracker.today
        // The toast sits over the whole page, not on the scroll view: on
        // the scroll view, taps on it fell through to the header under it.
        return lifecycle(presentations(page))
            .overlay(alignment: .top) { if isShown { undoToast } }
    }

    // MARK: - Page

    private var page: some View {
        let shown = habits.filter { $0.isActive(on: selectedDate) }
        let tracks = habits.map(\.track)
        let todayIsPerfect = DayLedger.summary(on: dayTracker.today, tracks: tracks).isPerfect
        let shownDay = selectedDate.startOfDay
        let doneIDs = Set(tracks.filter { $0.logDays.contains(shownDay) }.map(\.id))

        return PageScrollView {
            VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                VStack(alignment: .leading, spacing: 8) {
                    // The toast takes its place; the glass would show it.
                    topBar.opacity(undo == nil ? 1 : 0)
                    if isViewingToday, let next = DueGoals.next(goals, today: dayTracker.today) { nextGoal(next.goal, days: next.days) }
                    dayBar(shown: shown, doneIDs: doneIDs)
                }
                if isViewingToday { DueGoals(goals: goals, today: dayTracker.today) }

                if shown.isEmpty {
                    StarterCard(
                        title: goals.isEmpty ? "Start with one thing" : "What gets you there?",
                        message: "Small things you do often live here. Slide one each time you do it",
                        examples: ["Read 20 min", "Gym 3 times a week", "10k steps", "Meditate 10 min", "Water the plants every 3 days"],
                        onStart: onStart
                    )
                } else {
                    TodayHabitList(
                        habits: shown,
                        layout: TodayLayout(rawValue: layoutRaw) ?? .tiles,
                        selectedDate: selectedDate,
                        isPastDay: !isViewingToday,
                        doneIDs: doneIDs,
                        actions: actions(for:)
                    )

                    if !isViewingToday {
                        Button {
                            Haptics.selection()
                            selectedDate = .now
                        } label: {
                            HeaderLinkLabel("Today", icon: "arrow.uturn.forward")
                        }
                        .buttonStyle(.textLink)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .pageContentInsets()
        }
        .refreshable { await refreshHealth() }
        .overlay {
            if celebration > 0 {
                ConfettiView(origin: UnitPoint(x: 0.5, y: 0.2))
                    .id(celebration)
                    .ignoresSafeArea()
            }
        }
        .motion(AppMotion.settle, value: undo?.id)
        .onChange(of: todayIsPerfect) { wasPerfect, isPerfect in
            // Celebrate the log that finishes the day, never a page load.
            guard isPerfect, !wasPerfect, isViewingToday else { return }
            Haptics.celebrate()
            SoundEffects.perfectDay()
            celebration += 1
            // The toast that followed the finishing log says so.
            if var last = undo, last.wasLogged, last.day.isToday {
                last.completesDay = true
                undo = last
            }
        }
    }

    private func actions(for habit: Habit) -> HabitActions {
        HabitActions(
            open: { openHabit = habit },
            log: { logToday(habit) },
            undoToday: { undoToday(habit) },
            togglePastDay: { togglePastDay(habit) },
            edit: { editingHabit = habit },
            arrange: { showArrange = true },
            requestDelete: { pendingDelete = habit },
            startTimer: { timerHabit = habit },
            requestStopTimer: { pendingStop = habit }
        )
    }

    @ViewBuilder
    private var undoToast: some View {
        if let undo {
            UndoToast(
                message: undo.message,
                icon: undo.icon,
                tint: undo.tint,
                // "Perfect day" stays a little longer.
                lifetime: .seconds(undo.completesDay ? 6 : 4),
                onUndo: { revert(undo) },
                onDismiss: { if self.undo?.id == undo.id { self.undo = nil } }
            )
                .padding(.horizontal, AppLayout.pageHorizontal)
                .padding(.top, 4)
                .readableColumn()
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    // MARK: - Presentations

    private func presentations<V: View>(_ content: V) -> some View {
        content
            .navigationDestination(item: $openHabit) { habit in
                HabitDetailView(habit: habit)
            }
            .navigationDestination(isPresented: $showHistory) {
                HistoryView(onShareReport: onShareReport, onShareWeek: onShareWeek)
            }
            .navigationDestination(item: $editingHabit) { habit in
                EditHabitView(habit: habit)
            }
            .sheet(item: $timerHabit) { habit in
                TimerView(habit: habit)
            }
            // Full height: iOS 26 floats a shorter sheet clear of the
            // screen's edges, and this one should rise from the bottom.
            .sheet(isPresented: $showDatePicker) {
                DateBrowserSheet(selectedDate: $selectedDate)
            }
            .sheet(isPresented: $showArrange) {
                ArrangeHabitsSheet()
            }
            .alert(
                "Delete this habit?",
                isPresented: Binding(
                    get: { pendingDelete != nil },
                    set: { if !$0 { pendingDelete = nil } }
                ),
                presenting: pendingDelete
            ) { habit in
                Button("Delete", role: .destructive) { delete(habit) }
                Button("Cancel", role: .cancel) {}
            } message: { habit in
                Text("This permanently deletes \(habit.title) and its history.")
            }
            .confirmationDialog(
                "Stop the timer for \(pendingStop?.title ?? "this habit")?",
                isPresented: Binding(
                    get: { pendingStop != nil },
                    set: { if !$0 { pendingStop = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Stop", role: .destructive) {
                    Haptics.warning()
                    timerCenter.stop()
                }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("This session won't be logged.")
            }
    }

    // MARK: - Lifecycle

    private func lifecycle<V: View>(_ content: V) -> some View {
        content
            .task {
                WidgetSync.refresh(habits: habits, in: modelContext)
                // Permission is requested lazily when a reminder is turned on.
                await notifications.syncReminders(for: habits)
            }
            .task(id: HealthNeeds(habits: healthSources, goals: goalSources, isWaiting: isAdding)) {
                // Health is asked for only what habits read, never on a bare
                // first launch. The add page asks first when one is saved.
                guard !isAdding, !(healthSources.isEmpty && goalSources.isEmpty) else { return }
                if !goalSources.isEmpty {
                    await health.requestGoalAuthorization(for: goalSources)
                    await health.syncHealthKitGoals(in: modelContext)
                }
                guard !healthSources.isEmpty else { return }
                try? await health.requestAuthorization(for: healthSources)
                await health.syncHealthKitHabits(in: modelContext)
                // HealthKit change notifications keep health tiles near
                // real-time; the slow poll only catches what they miss.
                health.startObservingHealthKitHabits(in: modelContext)
                while (try? await Task.sleep(for: .seconds(300))) != nil {
                    await health.syncHealthKitHabits(in: modelContext)
                }
            }
            .task(id: habits.map(\.title)) {
                // Siri learns habit names only from this call.
                HabitShortcuts.updateAppShortcutParameters()
            }
            .onChange(of: reminderSignature) { _, _ in
                Task { await notifications.syncReminders(for: habits) }
            }
            .onChange(of: WidgetSync.signature(habits: habits, today: dayTracker.today)) { _, _ in
                WidgetSync.update(habits: habits)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    dayTracker.refresh()
                    WidgetSync.refresh(habits: habits, in: modelContext)
                    Task {
                        await health.syncHealthKitHabits(in: modelContext)
                        await health.syncHealthKitGoals(in: modelContext)
                        health.startObservingHealthKitHabits(in: modelContext)
                        // Picks up permission grants made in iOS Settings and
                        // re-anchors interval reminder chains after time away.
                        await notifications.syncReminders(for: habits)
                    }
                }
            }
    }

    // MARK: - Header

    private var topBar: some View {
        PageTopRow(shareLabel: "Send this day's report", canShare: !habits.isEmpty, onShare: { onShareReport(selectedDate) }) {
            DayTitle(selectedDate: $selectedDate, today: dayTracker.today, onPickDay: { showDatePicker = true }, onHistory: { showHistory = true })
        }
    }

    /// What all this is for: the days left to the next goal with one.
    private func nextGoal(_ goal: YearGoal, days: Int) -> some View {
        Button {
            Haptics.selection()
            onOpenGoals(goal)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: goal.symbol).foregroundStyle(goal.color.glyphTone)
                Text("\(days) days to \(goal.title)").foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.medium))
            .lineLimit(1)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.top, -8)
        .accessibilityHint("Opens Goals")
    }

    @ViewBuilder
    private func dayBar(shown: [Habit], doneIDs: Set<UUID>) -> some View {
        let summary = DayLedger.summary(on: selectedDate, tracks: habits.map(\.track))
        if summary.expected > 0 {
            DayBar(done: shown.filter { doneIDs.contains($0.id) }.map(\.color), expected: summary.expected)
                .padding(.top, 4)
        }
    }

    // MARK: - Reminder signature

    /// Order-insensitive fingerprint of every habit field that reminder
    /// scheduling depends on. Includes completion counts so logging or
    /// removing a log re-anchors interval chains, weekly bodies and learned
    /// reminder times.
    private var reminderSignature: String {
        habits
            .map { habit in
                [
                    habit.id.uuidString,
                    String(habit.reminderEnabled),
                    String(habit.reminderLearnsTime),
                    "\(habit.reminderHour):\(habit.reminderMinute)",
                    habit.reminderWeekdaysRaw,
                    habit.frequencyRaw,
                    habit.sourceRaw,
                    String(habit.weeklyTarget),
                    String(habit.intervalDays),
                    habit.title,
                    String(habit.completions?.count ?? 0),
                    String(habit.lastCompletionDate?.timeIntervalSince1970 ?? 0),
                ].joined(separator: "|")
            }
            .sorted()
            .joined(separator: ";")
    }

    // MARK: - Actions

    private func logToday(_ habit: Habit) {
        guard isViewingToday, habit.log(on: Date(), in: modelContext) != nil else { return }
        // Every log from Today lands here, so the chime can climb with the day.
        let today = DayLedger.summary(on: dayTracker.today, tracks: habits.map(\.track))
        SoundEffects.logChime(progress: today.fraction)
        undo = UndoLog(habit: habit, day: Date(), wasLogged: true)
    }

    private func undoToday(_ habit: Habit) {
        Haptics.undo()
        // The toast for this log would offer to take back what is gone.
        if let last = undo, last.habitID == habit.id, last.wasLogged, last.day.isToday { undo = nil }
        withMotion(AppMotion.snap) { habit.removeLog(on: Date(), in: modelContext) }
    }

    /// A past day logs with a slide and loses its log only from the menu,
    /// so neither happens by accident; the toast offers the way back. The
    /// slide or the menu plays the log's haptic.
    private func togglePastDay(_ habit: Habit) {
        let day = selectedDate
        if habit.isCompleted(on: day) {
            Haptics.undo()
            habit.removeLog(on: day, in: modelContext)
            undo = UndoLog(habit: habit, day: day, wasLogged: false)
        } else {
            SoundEffects.logChime()
            habit.log(on: day, in: modelContext)
            undo = UndoLog(habit: habit, day: day, wasLogged: true)
        }
    }

    private func revert(_ change: UndoLog) {
        undo = nil
        guard let habit = habits.first(where: { $0.id == change.habitID }) else { return }
        if change.wasLogged {
            habit.removeLog(on: change.day, in: modelContext)
        } else {
            habit.log(on: change.day, in: modelContext)
        }
    }

    private func delete(_ habit: Habit) {
        if undo?.habitID == habit.id { undo = nil }
        HabitLifecycle.delete(habit, in: modelContext, timer: timerCenter, notifications: notifications)
        pendingDelete = nil
    }

    private func refreshHealth() async {
        Haptics.light()
        await health.syncHealthKitHabits(in: modelContext)
        await health.syncHealthKitGoals(in: modelContext)
    }
}

// MARK: - Undo

/// The last change made from the grid, kept while its toast shows (four
/// seconds, or until swiped away) so the toast can take it back.
struct UndoLog: Equatable {
    let id = UUID()
    let habitID: UUID
    let title: String
    let color: Color
    let day: Date
    /// True when the change added a log; false when it removed one.
    let wasLogged: Bool
    /// Set when this log finished a perfect day, so the toast says so.
    var completesDay = false

    init(habit: Habit, day: Date, wasLogged: Bool) {
        self.habitID = habit.id
        self.title = habit.title
        self.color = habit.color
        self.day = day.startOfDay
        self.wasLogged = wasLogged
    }

    /// A check for a log, the way back for one taken away.
    var icon: String {
        wasLogged ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill"
    }

    /// The habit's color, or green once the day is perfect, as on
    /// its card.
    var tint: Color { completesDay ? AppColors.success : color }

    var message: String {
        if completesDay { return "Perfect day" }
        let when = day.isToday ? "" : " for \(day.relativeDayName)"
        return wasLogged ? "\(title) logged\(when)" : "\(title) unlogged\(when)"
    }
}

#Preview {
    @Previewable @State var day = Date.now
    let notifications = NotificationService()
    return NavigationStack {
        ContentView(selectedDate: $day, goals: [], onStart: { _ in }, onOpenGoals: { _ in })
            .background { AppBackground() }
    }
    .modelContainer(for: [Habit.self, HabitCompletion.self, YearGoal.self, GoalEntry.self], inMemory: true)
    .environment(HealthKitService())
    .environment(notifications)
    .environment(TimerCenter(notifications: notifications))
    .environment(DayTracker())
}
