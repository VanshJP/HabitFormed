import SwiftUI

/// Which workouts log a habit: a group of them, and then any of them on or off.
struct WorkoutRulePicker: View {
    @Binding var rule: WorkoutRule

    var body: some View {
        List {
            Section {
                ForEach(WorkoutRule.Base.allCases) { base in
                    row(base.label, isOn: rule == WorkoutRule(base)) { rule = WorkoutRule(base) }
                }
            } footer: {
                Text("Any workout leaves out walks, stretching and cooldowns.")
            }
            kinds(.cardio, "Cardio")
            kinds(.strength, "Strength")
            kinds(.other, "Other")
            kinds(.quiet, "Left out of any workout")
        }
        .navigationTitle("Workouts that count")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func kinds(_ group: WorkoutKind.Group, _ title: String) -> some View {
        Section(title) {
            ForEach(WorkoutKind.all.filter { $0.group == group }) { kind in
                row(kind.name, isOn: rule.counts(kind)) {
                    var next = rule
                    next.set(kind, to: !rule.counts(kind))
                    // Something has to count.
                    if !next.kinds.isEmpty { rule = next }
                }
            }
        }
    }

    private func row(_ title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.selection()
            action()
        } label: {
            HStack {
                Text(title).foregroundStyle(Color.primary)
                Spacer()
                if isOn { Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(.tint) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
