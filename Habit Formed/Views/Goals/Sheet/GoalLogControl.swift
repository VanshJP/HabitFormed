import SwiftData
import SwiftUI

/// The one way to log a goal, whatever it is: slide it done, slide to add,
/// set the number then slide, or a line saying what fills it in for you.
struct GoalLogControl: View {
    let goal: YearGoal
    let item: GoalItem
    let habits: [Habit]
    let onOpenHabit: (Habit) -> Void

    @Environment(\.modelContext) private var modelContext

    @State private var progress: CGFloat = 0
    @State private var isSliding = false
    @State private var amount: Double = 1
    /// The first reading is where a goal starts from, so it waits for a
    /// number of the person's own: the target it opens on would finish it.
    @State private var wasSet = false

    private var needsStart: Bool { goal.kind == .reach && item.start == nil && !wasSet && startAmount == goal.targetValue }

    var body: some View {
        Group {
            if goal.kind == .run {
                if let habit = habits.first(where: { goal.habitIDs.first == $0.id }) {
                    fills(by: "\(habit.title) on Today fills this in", symbol: habit.symbol) { onOpenHabit(habit) }
                }
            } else if goal.healthSource.isYearTotal {
                fills(by: "Apple Health fills this in", symbol: "heart.fill", action: nil)
            } else {
                VStack(spacing: 12) {
                    if asksAmount { AmountStepper(value: $amount, step: step, unit: goal.unitLabel) }
                    track
                        .opacity(needsStart ? 0.4 : 1)
                        .allowsHitTesting(!needsStart)
                        .accessibilityHidden(needsStart)
                }
                .padding(AppLayout.tilePadding)
                .completionFill(goal.color, amount: $progress, coat: goal.kind == .once && item.isDone ? 1 : 0, cornerRadius: AppLayout.cardRadius)
                .glassCard(tint: AppColors.identityTint(goal.color))
            }
        }
        .onAppear {
            progress = goal.kind == .once && item.isDone ? 1 : 0
            amount = startAmount
        }
        .onChange(of: amount) { if amount != startAmount { wasSet = true } }
    }

    private var track: some View {
        SlideToLogTrack(
            accent: goal.color,
            isLogged: goal.kind == .once && item.isDone,
            progress: $progress,
            isSliding: $isSliding,
            label: label,
            loggedLabel: goal.completedAt.map { "Done \($0.formatted(.dateTime.month(.wide).day()))" },
            onComplete: complete
        )
        .overlay(alignment: .trailing) {
            if goal.kind == .once && item.isDone {
                Button("Undo") {
                    Haptics.undo()
                    goal.setDone(false, in: modelContext)
                    withMotion(AppMotion.settle) { progress = 0 }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .frame(minHeight: AppLayout.minHitTarget)
                .padding(.trailing, SlideToLogTrack.knobSize + 4)
            }
        }
    }

    private func complete() {
        if goal.kind == .once {
            goal.setDone(true, in: modelContext)
            return
        }
        goal.log(asksAmount ? amount : 1, in: modelContext)
        // The knob rests at the end long enough to be felt, then goes home
        // ready for the next one.
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            withMotion(AppMotion.settle) { progress = 0 }
        }
    }

    // MARK: - Amounts

    /// A book is a book; a weight, a balance or five hundred dollars needs
    /// saying.
    private var asksAmount: Bool {
        switch goal.kind {
        case .once, .run: false
        case .count: goal.targetValue >= 50
        case .reach, .average: true
        }
    }

    private var label: String {
        switch goal.kind {
        case .once: "Slide when it's done"
        case .count: asksAmount ? "Slide to add" : "Slide to add one"
        case .reach where item.start == nil: needsStart ? "Set where you are now" : "Slide to start here"
        default: "Slide to log"
        }
    }

    /// A tap's worth: about a fiftieth of the way, on a round number.
    private var step: Double {
        if goal.unitLabel == "%" { return 0.1 }
        if goal.unitLabel == "hours" { return 0.25 }
        let size = goal.targetValue / (goal.kind == .count ? 50 : 100)
        let round = [0.5, 1, 5, 10, 50, 100, 500, 1000, 5000, 10_000]
        return round.last { $0 <= size } ?? 0.5
    }

    /// Users and subscribers are counted up from none; a weight or a
    /// percentage starts somewhere near where it is going.
    private var startAmount: Double {
        if goal.kind == .count { return step }
        if let latest = goal.logs.first?.value { return latest }
        let isCounted = goal.kind == .reach && !Self.measures.contains(goal.unitLabel.lowercased())
        return isCounted ? 0 : goal.targetValue
    }

    private static let measures: Set<String> = ["", "%", "lb", "lbs", "kg", "kgs", "bpm", "km", "mi", "miles", "hours", "min", "minutes", "points"]

    // MARK: - Filled in for you

    private func fills(by text: String, symbol: String, action: (() -> Void)?) -> some View {
        Panel {
            Button { action?() } label: {
                ListRowLabel(icon: symbol, tint: goal.color, title: text, trailing: action == nil ? .none : .chevron)
            }
            .buttonStyle(RowPressStyle())
            .disabled(action == nil)
        }
    }
}
