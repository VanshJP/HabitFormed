import Foundation
import HealthKit
import SwiftData

/// Where the habits are kept: `default.store` in the App Group, the same file as
/// in every version of this app that had habits.
enum HabitStore {
    /// It would not open. The app says so, and never goes on with an empty one.
    private(set) static var isBroken = false

    static let container: ModelContainer = {
        let schema = Schema([Habit.self, HabitCompletion.self, YearGoal.self, GoalEntry.self])
        let isReal = !Demo.isOn && !Demo.isTesting
        do {
            let container = try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: !isReal))
            #if DEBUG
            fillDemo(container.mainContext)
            #endif
            return container
        } catch {
            isBroken = true
            do {
                return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
            } catch {
                fatalError("No store would open: \(error)")
            }
        }
    }()

    static var context: ModelContext { container.mainContext }

    /// In the order Today shows them.
    static func habits() -> [Habit] {
        (try? context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.sortOrder), SortDescriptor(\.createdAt)]))) ?? []
    }

    static func habit(_ id: UUID) -> Habit? { habits().first { $0.id == id } }

    /// After habits were written from outside Today, which may not be there to see it.
    static func refresh() async {
        let habits = habits()
        WidgetSync.refresh(habits: habits, in: context)
        await NotificationService().syncReminders(for: habits)
    }
}

#if DEBUG
private extension HabitStore {
    /// Habits with two months behind them, for `-demo`. In memory.
    static func fillDemo(_ context: ModelContext) {
        guard let name = Demo.name, name != "empty" else { return }
        typealias Row = (title: String, symbol: String, color: Int, frequency: HabitFrequency, perWeek: Int, source: HealthKitSource, minutes: Int, chance: Double, today: Bool)
        let rows: [Row] = [
            ("Floss", "mouth.fill", 0, .weekly, 2, .none, 0, 0.35, false),
            ("Read", "book.fill", 7, .daily, 7, .none, 20, 0.85, true),
            ("Strength training", "dumbbell.fill", 5, .weekly, 3, .none, 0, 0.45, false),
            ("Piano", "pianokeys", 3, .daily, 7, .none, 0, 0.7, true),
            ("10k steps", "figure.walk", 8, .daily, 7, .steps, 0, 0.8, false),
            ("Water the plant", "leaf.fill", 1, .interval, 7, .none, 0, 0.3, false),
            ("Cardio", "figure.run", 6, .weekly, 3, .none, 0, 0.4, false),
        ]
        var state: UInt64 = 7
        func roll() -> Double {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(state >> 40) / Double(1 << 24)
        }
        for (i, row) in rows.enumerated() {
            let habit = Habit(title: row.title, symbol: row.symbol, colorHex: AppColors.tilePalette[row.color].hexString, frequency: row.frequency, weeklyTarget: row.perWeek,
                              source: row.source, targetValue: row.source.defaultTarget, timerDurationSeconds: row.minutes * 60, sortOrder: i)
            habit.createdAt = Date().adding(days: -60)
            habit.workouts = HabitGuess.read(row.title).workouts
            let kinds = habit.workouts.map { rule in [.running, .pickleball, .traditionalStrengthTraining, .highIntensityIntervalTraining].map { WorkoutKind($0) }.filter(rule.counts) } ?? []
            context.insert(habit)
            for ago in 0...60 where name == "done" && ago == 0 || (ago == 0 ? row.today : roll() < row.chance) {
                let day = Date().startOfDay.adding(days: -ago)
                let log = HabitCompletion(date: day, value: habit.targetValue, habit: habit)
                log.loggedAt = ago == 0 ? .now : day.addingTimeInterval(Double(30_000 + i * 5_000))
                context.insert(log)
                if !kinds.isEmpty { log.says(Workout(kind: kinds[ago % kinds.count], start: log.loggedAt, end: log.loggedAt, minutes: Double(24 + ago % 5 * 11))) }
            }
        }
        try? context.save()
    }
}
#endif
