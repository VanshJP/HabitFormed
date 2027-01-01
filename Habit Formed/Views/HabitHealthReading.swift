import SwiftUI

/// Where a habit that Apple Health checks off stands today, or this week.
struct HabitHealthReading: View {
    let habit: Habit
    @Environment(HealthKitService.self) private var health

    var body: some View {
        let weekly = habit.frequency == .weekly
        let value = (weekly ? health.liveWeeklyValues : health.liveValues)[habit.source.rawValue] ?? 0
        let fraction = habit.targetValue > 0 ? value / habit.targetValue : 0
        VStack(alignment: .leading, spacing: 8) {
            Text("\(habit.source.compactValue(value)) of \(habit.source.compactValue(habit.targetValue))\(habit.source.compactUnit)\(weekly ? " this week" : "")")
                .monospacedDigit()
            MeterBar(fraction: fraction, color: habit.color.glyphTone, height: 6).motion(AppMotion.settle, value: fraction)
            // iOS never tells an app that it was turned down.
            Text(value == 0 ? "Still 0? Turn it on in Settings, Privacy & Security, Health." : "Checks itself off when you get there.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}
