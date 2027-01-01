import SwiftUI

/// How a habit is logged, how often, and the one setting each needs.
struct HabitPlanSection: View {
    @Binding var draft: HabitDraft

    var body: some View {
        Section {
            Picker("Log it by", selection: Binding { draft.kind } set: { draft.setKind($0) }) {
                ForEach(HabitTrackKind.allCases) { Text($0.label).tag($0) }
            }
            switch draft.kind {
            case .manual: EmptyView()
            case .timer: Stepper("\(minutes) minutes", value: Binding { minutes } set: { draft.timerDurationSeconds = $0 * 60 }, in: 1...240, step: minutes < 5 ? 1 : 5)
            case .workout: NavigationLink { WorkoutRulePicker(rule: $draft.workouts) } label: { LabeledContent("Workouts that count", value: draft.workouts.label) }
            case .health:
                Picker("Measure", selection: Binding { draft.source } set: { draft.setSource($0) }) {
                    ForEach(HealthKitSource.allCases.filter { $0 != .none }) { Text($0.label).tag($0) }
                }
                LabeledContent(draft.frequency == .weekly ? "Goal a week" : "Goal a day") {
                    HStack(spacing: 4) {
                        TextField("0", value: $draft.targetValue, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                        Text(draft.source.unitSuffix.trimmed)
                    }
                }
            }
            Picker("How often", selection: Binding { draft.frequency } set: { draft.setFrequency($0) }) {
                // Every few days counts from the last log of a day.
                ForEach(draft.allowsInterval ? HabitFrequency.allCases : [.daily, .weekly]) { Text($0.shortLabel).tag($0) }
            }
            if draft.frequency == .weekly, draft.kind != .health {
                Stepper(draft.weeklyTarget == 1 ? "Once a week" : "\(draft.weeklyTarget) times a week", value: $draft.weeklyTarget, in: 1...7)
            }
            if draft.frequency == .interval { Stepper("Every \(draft.intervalDays) days", value: $draft.intervalDays, in: 2...90) }
        } footer: {
            switch draft.kind {
            case .health: Text("It checks itself off when you get there.")
            case .workout: Text("A workout of \(Int(WorkoutRule.shortest)) minutes or more in Apple Health logs its day, from your Apple Watch or any other app. You can slide it too.")
            case .manual, .timer: EmptyView()
            }
        }
    }

    private var minutes: Int { max(draft.timerDurationSeconds / 60, 1) }
}
