import SwiftData
import SwiftUI

/// One habit's page: its streak, today's log with a note, its days as a calendar
/// where a tap fixes one, and the latest logs.
struct HabitDetailView: View {
    let habit: Habit

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(TimerCenter.self) private var timerCenter
    @Environment(NotificationService.self) private var notifications
    @Environment(DayTracker.self) private var dayTracker

    @State private var showingTimer = false
    @State private var showingEdit = false
    @State private var confirmDelete = false
    /// Set by Delete. The habit goes once this page is off screen, because a page
    /// still drawing would read a model whose data no longer exists.
    @State private var deleteOnClose = false
    @FocusState private var noteFocused: Bool

    private static let weeks = 12

    var body: some View {
        // Re-render at midnight so the button goes back to "Log today".
        let _ = dayTracker.today
        List {
            Section { HabitFacts(habit: habit) }
            today
            Section {
                ActivityHeatMap(completionDates: habit.completionDates, accent: habit.color, weeks: Self.weeks, cellSpacing: 4, cornerRadius: 4, onToggleDay: toggle)
                    .padding(.vertical, 4)
            } header: {
                Text("Last \(Self.weeks) weeks")
            } footer: {
                Text("Tap a day to add or remove its log.")
            }
            recent
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(habit.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu("More", systemImage: "ellipsis") {
                Button("Edit", systemImage: "pencil") { showingEdit = true }
                Button("Delete", systemImage: "trash", role: .destructive) { confirmDelete = true }
            }
        }
        .onDisappear {
            guard deleteOnClose else { return }
            HabitLifecycle.delete(habit, in: modelContext, timer: timerCenter, notifications: notifications)
        }
        .sheet(isPresented: $showingTimer) { TimerView(habit: habit) }
        .navigationDestination(isPresented: $showingEdit) { AddHabitView(habit: habit) }
        .alert("Delete this habit?", isPresented: $confirmDelete) {
            Button("Delete", role: .destructive) { deleteOnClose = true; dismiss() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This permanently deletes \(habit.title) and its history.") }
    }

    // MARK: - Today

    private var today: some View {
        Section("Today") {
            if let entry = habit.todayCompletion {
                HStack {
                    Label(entry.workoutText ?? "Logged at \(entry.loggedAt.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle.fill")
                        .labelStyle(HabitLabelStyle(color: habit.color))
                    Spacer()
                    Button("Undo") {
                        Haptics.undo()
                        habit.removeLog(on: Date(), in: modelContext)
                    }
                    .buttonStyle(.borderless)
                }
                TextField("Add a note", text: Binding(get: { entry.note }, set: { entry.note = $0 }), axis: .vertical)
                    .lineLimit(1...4)
                    .focused($noteFocused)
                    .onChange(of: noteFocused) { if !noteFocused { try? modelContext.save() } }
            } else if habit.trackKind == .health {
                HabitHealthReading(habit: habit)
            } else {
                Button("Log today", systemImage: "checkmark") {
                    Haptics.success()
                    SoundEffects.logChime()
                    habit.log(in: modelContext)
                }
            }
            if habit.timerDurationSeconds > 0, !habit.isCompletedToday {
                Button(timerLabel, systemImage: "timer") { showingTimer = true }
            }
        }
        .motion(AppMotion.settle, value: habit.isCompletedToday)
    }

    private var timerLabel: String {
        guard timerCenter.habitID == habit.id else { return "Start \(habit.timerDurationSeconds / 60) min timer" }
        return "\(timerCenter.isRunning ? "Open" : "Resume") timer, \(TimerView.clock(timerCenter.remainingInterval(at: .now))) left"
    }

    // MARK: - Days

    private func toggle(_ day: Date) {
        if habit.isCompleted(on: day) {
            Haptics.undo()
            habit.removeLog(on: day, in: modelContext)
        } else {
            Haptics.success()
            habit.log(on: day, in: modelContext)
        }
    }

    @ViewBuilder private var recent: some View {
        // The calendar has every day, so only the latest are listed.
        let logs = Array((habit.completions ?? []).sorted { $0.date > $1.date }.prefix(10))
        if !logs.isEmpty {
            Section("Latest") {
                ForEach(logs) { LogRow(log: $0) }
                    .onDelete { offsets in
                        Haptics.undo()
                        for day in offsets.map({ logs[$0].date }) { habit.removeLog(on: day, in: modelContext) }
                    }
            }
        }
    }
}

/// Its streak, and how it is kept.
private struct HabitFacts: View {
    let habit: Habit

    var body: some View {
        let streak = habit.displayStreak
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(streak)").font(.largeTitle.bold()).monospacedDigit().contentTransition(.numericText(value: Double(streak)))
                Text("\(habit.streakUnit(for: streak)) in a row").foregroundStyle(.secondary)
                Spacer()
                Image(systemName: habit.symbol).font(.title2).foregroundStyle(habit.color.glyphTone).accessibilityHidden(true)
            }
            .motion(AppMotion.snap, value: streak)
            Text(facts).font(.subheadline).foregroundStyle(.secondary)
            if let rule = habit.workouts { Text("Logged by Apple Health: \(rule.label)").font(.subheadline).foregroundStyle(.secondary) }
            if let routine { Text(routine).font(.subheadline).foregroundStyle(.secondary) }
        }
        .padding(.vertical, 2)
    }

    /// "3 times a week, 48 logs, 1 of 3 this week".
    private var facts: String {
        let count = habit.completions?.count ?? 0
        let often = switch habit.frequency {
        case .daily: "Every day"
        case .weekly: habit.weeklyTarget == 1 ? "Once a week" : "\(habit.weeklyTarget) times a week"
        case .interval: "Every \(habit.intervalDays) days"
        }
        let now = switch (habit.frequency, habit.daysUntilDue) {
        case (.interval, nil): "not logged yet"
        case (.interval, let days?) where days <= 0: "due today"
        case (.interval, let days?): days == 1 ? "next tomorrow" : "next in \(days) days"
        case (.weekly, _): "\(habit.completionsThisWeek) of \(habit.weeklyTarget) this week"
        default: "\(habit.completionsThisWeek) this week"
        }
        return [often, count == 1 ? "1 log" : "\(count) logs", now].joined(separator: ", ")
    }

    /// When it is usually logged, and when it reminds.
    private var routine: String? {
        let usual = habit.usualLogMinute.map { "Usually around \(ReminderTime(minuteOfDay: $0).label)" }
        guard habit.reminderEnabled else { return usual }
        let days = habit.pickedReminderDays.map { " \(ReminderDays.label($0))" } ?? ""
        let reminds = "Reminds you\(days) at \(habit.reminderFireTime.label)"
        return usual.map { "\($0). \(reminds)" } ?? reminds
    }
}

/// One log: its day, its note, and when it was made.
struct LogRow: View {
    let log: HabitCompletion

    var body: some View {
        LabeledContent {
            Text(made).monospacedDigit()
        } label: {
            Text(log.date.relativeDayName)
            if let workout = log.workoutText { Text(workout) }
            if !log.note.isEmpty { Text(log.note) }
        }
    }

    /// A log added later for a day gone by shows no time, since it was not done then.
    private var made: String {
        let amount = log.habit.flatMap { $0.source == .none ? nil : $0.source.compactValue(log.value) }
        let time = log.loggedAt.isSameDay(as: log.date) ? log.loggedAt.formatted(date: .omitted, time: .shortened) : nil
        return [amount, amount == nil ? time : nil].compactMap(\.self).joined(separator: ", ")
    }
}
