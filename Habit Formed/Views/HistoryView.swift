import SwiftData
import SwiftUI

/// Every habit at once: days in a row with all of them done, the last weeks, each
/// streak, and the days one by one.
struct HistoryView: View {
    var openReport: (Date, ReportScope) -> Void = { _, _ in }

    @Environment(DayTracker.self) private var dayTracker
    @Query(sort: [SortDescriptor(\HabitCompletion.date, order: .reverse)]) private var logs: [HabitCompletion]
    @Query(sort: [SortDescriptor(\Habit.sortOrder), SortDescriptor(\Habit.createdAt)]) private var habits: [Habit]

    @State private var detail: Habit?
    /// How many days are listed.
    @State private var shownDays = 30

    private static let weeks = 12

    var body: some View {
        // Re-render at midnight so that "Today" stays true.
        let today = dayTracker.today
        // Worked out once for the whole page.
        let tracks = habits.map(\.track)
        List {
            if habits.isEmpty {
                ContentUnavailableView("Nothing logged yet", systemImage: "clock", description: Text("Slide a habit on Today and it shows up here."))
            } else {
                Section {
                    LabeledContent("Full days in a row", value: "\(DayLedger.perfectStreak(tracks: tracks))")
                    LabeledContent("Longest run", value: "\(DayLedger.bestPerfectStreak(tracks: tracks))")
                    Button("Share this week", systemImage: "square.and.arrow.up") { openReport(today, .week) }
                }
                Section("Last \(Self.weeks) weeks") {
                    ConsistencyHeatMap(summaries: Dictionary(uniqueKeysWithValues: DayLedger.summaries(endingOn: today, count: Self.weeks * 7, tracks: tracks).map { ($0.date, $0) }), weeks: Self.weeks)
                        .padding(.vertical, 4)
                }
                streaks
                days(tracks, today: today)
            }
        }
        .navigationTitle("History")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $detail) { HabitDetailView(habit: $0) }
    }

    private var streaks: some View {
        Section("In a row") {
            ForEach(habits.map { (habit: $0, streak: $0.displayStreak) }.sorted { $0.streak > $1.streak }, id: \.habit.id) { row in
                Button { detail = row.habit } label: {
                    LabeledContent {
                        Text("\(row.streak) \(row.habit.streakUnit(for: row.streak))").monospacedDigit()
                    } label: {
                        Label(row.habit.title, systemImage: row.habit.symbol).labelStyle(HabitLabelStyle(color: row.habit.color))
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder private func days(_ tracks: [HabitTrack], today: Date) -> some View {
        let groups = Dictionary(grouping: logs, by: \.date.startOfDay).sorted { $0.key > $1.key }
        let shown = groups.prefix { $0.key >= today.adding(days: -shownDays) }
        if !groups.isEmpty {
            Section("Days") {
                ForEach(shown, id: \.key) { day, logs in
                    DisclosureGroup {
                        ForEach(logs.sorted { $0.loggedAt < $1.loggedAt }) { log in
                            LabeledContent {
                                if log.loggedAt.isSameDay(as: log.date) { Text(log.loggedAt.formatted(date: .omitted, time: .shortened)) }
                            } label: {
                                Label(log.habit?.title ?? "Deleted habit", systemImage: log.habit?.symbol ?? "circle").labelStyle(HabitLabelStyle(color: log.habit?.color ?? .gray))
                                if !log.note.isEmpty { Text(log.note) }
                            }
                        }
                        Button("Share report", systemImage: "square.and.arrow.up") { openReport(day, .day) }
                    } label: {
                        let summary = DayLedger.summary(on: day, tracks: tracks, today: today)
                        LabeledContent(day.relativeDayName) {
                            Text(summary.expected > 0 ? "\(summary.done) of \(summary.expected)" : "\(logs.count)")
                                .monospacedDigit()
                                .foregroundStyle(summary.isPerfect ? AnyShapeStyle(AppColors.success) : AnyShapeStyle(.secondary))
                        }
                    }
                }
                if shown.count < groups.count { Button("Show earlier days") { shownDays += 30 } }
            }
        }
    }
}
