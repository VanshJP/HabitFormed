import SwiftData
import SwiftUI

/// The goals with a day this week, over Today's habits, so a race or a
/// launch is there to slide on the day without opening Goals.
struct DueGoals: View {
    let goals: [YearGoal]
    let today: Date

    static let window = 7

    var body: some View {
        let due = Self.dated(goals, today: today).filter { entry in
            guard entry.goal.kind == .once, (-Self.window...Self.window).contains(entry.days) else { return false }
            return entry.goal.completedAt.map { $0.isSameDay(as: today) } ?? true
        }
        if !due.isEmpty {
            VStack(spacing: 8) {
                ForEach(due, id: \.goal.id) { DueGoalRow(goal: $0.goal, days: $0.days) }
            }
        }
    }

    /// The next open day past this week, for the line under Today's title.
    static func next(_ goals: [YearGoal], today: Date) -> (goal: YearGoal, days: Int)? {
        dated(goals, today: today).first { $0.days > window && $0.goal.completedAt == nil }
    }

    /// Goals with a day, soonest first.
    private static func dated(_ goals: [YearGoal], today: Date) -> [(goal: YearGoal, days: Int)] {
        let day = today.startOfDay
        return goals.compactMap { goal in goal.targetDate.map { (goal: goal, days: GoalMath.days(from: day, to: $0)) } }
            .sorted { $0.days < $1.days }
    }
}

/// One due goal, shaped like Today's rows: slide it done.
private struct DueGoalRow: View {
    let goal: YearGoal
    let days: Int

    @Environment(\.modelContext) private var modelContext
    @State private var fill: CGFloat = 0
    @State private var isSliding = false

    private let radius: CGFloat = SlideToLogTrack.trackHeight / 2 + 10

    var body: some View {
        let isDone = goal.completedAt != nil
        HStack(spacing: 12) {
            IconChip(icon: goal.symbol, tint: isDone ? .white : goal.color, size: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(goal.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(isDone ? "Done" : when)
                    .font(.caption)
                    .foregroundStyle(isDone ? Color.white : days <= 0 ? goal.color.glyphTone : .secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            SlideToLogTrack(accent: goal.color, isLogged: isDone, progress: $fill, isSliding: $isSliding, showsLabel: false) {
                goal.setDone(true, in: modelContext)
            }
            .frame(width: 120)
        }
        .padding(.leading, radius - 13)
        .padding([.trailing, .vertical], 10)
        .completionFill(goal.color, amount: $fill, coat: isDone ? 1 : 0, cornerRadius: radius)
        .glassCard(cornerRadius: radius, tint: AppColors.identityTint(goal.color))
        .contextMenu {
            if isDone && !isSliding {
                Button("Not done yet", systemImage: "arrow.uturn.backward") {
                    Haptics.undo()
                    goal.setDone(false, in: modelContext)
                    withMotion(AppMotion.settle) { fill = 0 }
                }
            }
        }
        .motion(AppMotion.settle, value: isDone)
        .onAppear { fill = isDone ? 1 : 0 }
        .onChange(of: isDone) { withMotion(AppMotion.settle) { fill = isDone ? 1 : 0 } }
    }

    private var when: String {
        switch days {
        case 0: "Today"
        case 1: "Tomorrow"
        case 2...: "In \(days) days"
        case -1: "Yesterday"
        default: "\(-days) days ago"
        }
    }
}
