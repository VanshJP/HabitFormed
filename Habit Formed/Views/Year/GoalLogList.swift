import SwiftUI
import SwiftData

/// The latest logs, each removable.
struct GoalLogList: View {
    let goal: YearGoal
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        let logs = goal.logs.prefix(8)
        if !logs.isEmpty {
            GlassSection("Logs") {
                Panel(dividerInset: RowLayout.horizontalPadding) {
                    ForEach(Array(logs)) { log in
                        HStack {
                            Text((goal.kind == .count ? "+" : "") + log.value.formatted(.number.precision(.fractionLength(0...2))) + (goal.unitLabel == "%" ? "%" : ""))
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.white)
                            Text(log.date.formatted(.dateTime.month(.abbreviated).day()) + (log.fromHealth ? ", Apple Health" : ""))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button { remove(log) } label: {
                                Image(systemName: "xmark")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove this log")
                        }
                        .padding(.leading, RowLayout.horizontalPadding)
                    }
                }
            }
        }
    }

    private func remove(_ log: GoalEntry) {
        Haptics.undo()
        withMotion(AppMotion.settle) {
            log.goal = nil
            modelContext.delete(log)
            try? modelContext.save()
        }
    }
}
