import AppIntents
import SwiftUI
import SwiftData

/// The day's habits: a week to pick a day from, and a tile for each habit, filled
/// with its colour once it is done.
struct TodayView: View {
    var isShown: Bool
    var openReport: (Date, ReportScope) -> Void = { _, _ in }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(HealthKitService.self) private var health
    @Environment(NotificationService.self) private var notifications
    @Environment(TimerCenter.self) private var timerCenter
    @Environment(DayTracker.self) private var dayTracker
    @Environment(Notices.self) private var notices

    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)])
    private var all: [Habit]

    @State private var openHabit: Habit?
    @State private var editingHabit: Habit?
    @State private var door: Door?
    @State private var timerHabit: Habit?
    @State private var pendingDelete: Habit?
    @State private var pendingStop: Habit?
    @State private var selectedDate: Date = .now
    /// The last day the week strip shows; nil keeps it on today. Only the
    /// calendar and "Today" move it, so tapping a strip day never slides the
    /// strip under the finger.
    @State private var stripAnchor: Date?
    @State private var showDatePicker = false
    @State private var showArrange = false

    @AppStorage(AppPreferences.todayLayout) private var layoutRaw = TodayLayout.tiles.rawValue

    /// What Health is asked for.
    private struct HealthAsk: Equatable { var sources: Set<HealthKitSource>, workouts: Bool }
    private enum Door: Hashable { case add, history, settings }

    /// A habit whose days in a row are made asks for nothing more.
    private var habits: [Habit] { all.filter { $0.isActive(on: selectedDate) } }

    /// The Health types today's habits read, so Health is only ever asked
    /// for those.
    private var healthSources: Set<HealthKitSource> {
        Set(all.map(\.source).filter { $0 != .none })
    }

    private var countsWorkouts: Bool { all.contains { $0.trackKind == .workout } }

    private var isViewingToday: Bool {
        // Against `dayTracker.today` so a midnight rollover flips this.
        selectedDate.isSameDay(as: dayTracker.today)
    }

    var body: some View {
        // Re-render when the calendar day rolls over.
        let _ = dayTracker.today
        lifecycle(presentations(page)).toolbar { if isShown { tools } }
    }

    // MARK: - Page

    private var page: some View {
        let habits = habits, tracks = all.map(\.track)
        let week = DayLedger.summaries(endingOn: stripAnchor ?? dayTracker.today, count: 7, tracks: tracks)
        let isPerfect = DayLedger.summary(on: dayTracker.today, tracks: tracks).isPerfect
        let day = selectedDate.startOfDay
        let doneIDs = Set(tracks.filter { $0.logDays.contains(day) }.map(\.id))

        return VStack(spacing: 16) {
            if habits.isEmpty {
                ContentUnavailableView {
                    Label("No habits yet", systemImage: "square.grid.2x2").onPaper()
                } description: {
                    Text("Add one, then slide its tile each day you do it.").onPaper()
                } actions: {
                    Button("Add a habit") { door = .add }.buttonStyle(.borderedProminent)
                }
                .padding(.top, 60)
            } else {
                WeekStrip(summaries: week, selectedDate: $selectedDate)
                TodayHabitList(
                    habits: habits, layout: TodayLayout(rawValue: layoutRaw) ?? .tiles, selectedDate: selectedDate,
                    isPastDay: !isViewingToday, doneIDs: doneIDs, actions: actions(for:)
                )
                if !isViewingToday {
                    Button("Back to today", action: backToToday).buttonStyle(.bordered)
                } else if isPerfect {
                    Button("Share today\u{2019}s report", systemImage: "square.and.arrow.up") { openReport(.now, .day) }.buttonStyle(.bordered)
                }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 16)
        .onChange(of: isPerfect) { was, isPerfect in
            // The log that finishes the day, and never a page that loads.
            guard isPerfect, !was, isViewingToday else { return }
            Haptics.celebrate()
            SoundEffects.perfectDay()
            if var last = notices.current, last.habitID != nil, last.undo != nil {
                last.message = "All done today"
                notices.show(last)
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

    // MARK: - Tools

    @ToolbarContentBuilder private var tools: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button { showDatePicker = true } label: {
                HStack(spacing: 5) {
                    Text(monthTitle).font(.title2.bold()).fixedSize().onPaper()
                    Image(systemName: "chevron.down").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(monthTitle), pick a date")
        }
        .sharedBackgroundVisibility(.hidden)
        ToolbarItemGroup(placement: .topBarTrailing) {
            // The day shown, so that a day gone by shares its own.
            Button("Share report", systemImage: "square.and.arrow.up") { openReport(selectedDate, .day) }
            Button("History", systemImage: "clock") { door = .history }
            Button("Settings", systemImage: "gearshape") { door = .settings }
            Button("Add habit", systemImage: "plus") { door = .add }
        }
    }

    /// "October", or "Oct 2026" when that is not this year.
    private var monthTitle: String {
        let isThisYear = Calendar.current.isDate(selectedDate, equalTo: dayTracker.today, toGranularity: .year)
        return selectedDate.formatted(isThisYear ? .dateTime.month(.wide) : .dateTime.month(.abbreviated).year())
    }

    // MARK: - Presentations

    private func presentations<V: View>(_ content: V) -> some View {
        content
            .navigationDestination(item: $openHabit) { habit in
                HabitDetailView(habit: habit)
            }
            .navigationDestination(item: $door) { door in
                switch door {
                case .add: AddHabitView()
                case .history: HistoryView(openReport: openReport)
                case .settings: SettingsView()
                }
            }
            .navigationDestination(item: $editingHabit) { habit in
                AddHabitView(habit: habit)
            }
            .sheet(item: $timerHabit) { habit in
                TimerView(habit: habit)
            }
            .sheet(isPresented: $showDatePicker, onDismiss: anchorStrip) {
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
                WidgetSync.refresh(habits: all, in: modelContext)
                // Permission is requested lazily when a reminder is turned on.
                await notifications.syncReminders(for: all)
            }
            #if DEBUG
            .task { openDemo() }
            #endif
            .task(id: HealthAsk(sources: healthSources, workouts: countsWorkouts)) {
                // Health is asked for only what habits read, never on a bare
                // first launch. The add page asks first when one is saved.
                guard !healthSources.isEmpty || countsWorkouts, !Demo.isOn else { return }
                try? await health.requestAuthorization(for: healthSources, workouts: countsWorkouts)
                await health.syncHealthKitHabits(in: modelContext)
                // HealthKit change notifications keep health tiles near
                // real-time; the slow poll only catches what they miss.
                health.startObservingHealthKitHabits(in: modelContext)
                while (try? await Task.sleep(for: .seconds(300))) != nil {
                    await health.syncHealthKitHabits(in: modelContext)
                }
            }
            .task(id: all.map(\.title)) {
                // Siri learns habit names only from this call.
                AppShortcuts.updateAppShortcutParameters()
            }
            .onChange(of: reminderSignature) { _, _ in
                Task { await notifications.syncReminders(for: all) }
            }
            .onChange(of: WidgetSync.signature(habits: all, today: dayTracker.today)) { _, _ in
                WidgetSync.update(habits: all)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    dayTracker.refresh()
                    WidgetSync.refresh(habits: all, in: modelContext)
                    Task {
                        await health.syncHealthKitHabits(in: modelContext)
                        health.startObservingHealthKitHabits(in: modelContext)
                        // Picks up permission grants made in iOS Settings and
                        // re-anchors interval reminder chains after time away.
                        await notifications.syncReminders(for: all)
                    }
                }
            }
    }

    #if DEBUG
    private func openDemo() {
        switch Demo.opens {
        case "habit": openHabit = all.indices.contains(Demo.goalIndex) ? all[Demo.goalIndex] : nil
        case "timer": timerHabit = all.first { $0.timerDurationSeconds > 0 }
        case "history": door = .history
        case "settings": door = .settings
        case "new": door = .add
        default: break
        }
    }
    #endif

    // MARK: - Days

    /// After the calendar closes: keep the strip on this week when the picked
    /// day is in it, otherwise move it back so the picked day sits inside.
    private func anchorStrip() {
        let today = dayTracker.today
        let selected = selectedDate.startOfDay
        stripAnchor = selected < today.adding(days: -6) ? min(today, selected.adding(days: 3)) : nil
    }

    private func backToToday() {
        Haptics.selection()
        selectedDate = .now
        stripAnchor = nil
    }

    // MARK: - Reminder signature

    /// Order-insensitive fingerprint of every habit field that reminder
    /// scheduling depends on. Includes completion counts so logging or
    /// removing a log re-anchors interval chains, weekly bodies and learned
    /// reminder times.
    private var reminderSignature: String {
        all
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
        // Every slide on Today lands here, so the chime can climb with the day.
        SoundEffects.logChime(progress: DayLedger.summary(on: dayTracker.today, tracks: all.map(\.track)).fraction)
        tell(habit, "\(habit.title) logged", day: Date(), wasLogged: true)
    }

    private func undoToday(_ habit: Habit) {
        Haptics.undo()
        notices.clear(habit: habit.id)
        withMotion(AppMotion.snap) { habit.removeLog(on: Date(), in: modelContext) }
    }

    /// A day gone by is logged with a slide, and loses its log only from the menu,
    /// so that neither happens by accident.
    private func togglePastDay(_ habit: Habit) {
        let day = selectedDate, when = day.relativeDayName
        if habit.isCompleted(on: day) {
            Haptics.undo()
            habit.removeLog(on: day, in: modelContext)
            tell(habit, "\(habit.title) taken off \(when)", day: day, wasLogged: false)
        } else {
            SoundEffects.logChime()
            habit.log(on: day, in: modelContext)
            tell(habit, "\(habit.title) logged for \(when)", day: day, wasLogged: true)
        }
    }

    private func tell(_ habit: Habit, _ message: String, day: Date, wasLogged: Bool) {
        let (id, context) = (habit.id, modelContext)
        notices.show(Notice(message: message, icon: wasLogged ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill", tint: habit.color.glyphTone, habitID: id) {
            guard let habit = HabitStore.habit(id) else { return }
            withMotion(AppMotion.settle) { if wasLogged { habit.removeLog(on: day, in: context) } else { habit.log(on: day, in: context) } }
        })
    }

    private func delete(_ habit: Habit) {
        notices.clear(habit: habit.id)
        HabitLifecycle.delete(habit, in: modelContext, timer: timerCenter, notifications: notifications)
        pendingDelete = nil
    }
}
