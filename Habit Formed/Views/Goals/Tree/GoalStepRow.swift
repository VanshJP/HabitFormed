import SwiftUI

/// One branch of a tree: a step, or a habit that feeds the goal above it.
/// Tap its circle to check a step off, anywhere else to open it, and hold it
/// to move it.
struct GoalStepRow: View {
    let row: GoalTree.Row
    let item: GoalItem
    /// The habit itself, for a habit's branch.
    let habit: Habit?
    /// The color of the goal at the top.
    let treeColor: Color
    let isNext: Bool
    let today: Date
    let onOpen: () -> Void
    let onToggle: () -> Void
    let onFold: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            GoalFace(item: item, habit: habit, isNext: isNext, today: today, onOpen: onOpen, onToggle: onToggle)
            if row.count > 0 { FoldButton(isOpen: row.isOpen, title: item.title, action: onFold) }
        }
        .padding(.leading, TreeLayout.page.center(row.depth) - TreeLayout.page.node / 2)
        .padding(.vertical, 4)
        .background { Branches(row: row, isDone: item.isDone, color: treeColor.glyphTone) }
    }
}

/// A goal's circle and words, shared by a branch and by the card of a goal
/// with no steps yet.
struct GoalFace: View {
    let item: GoalItem
    var habit: Habit?
    var isNext = false
    let today: Date
    let onOpen: () -> Void
    let onToggle: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: canToggle ? onToggle : onOpen) {
                GoalNode(item: item, isNext: isNext)
                    .frame(minHeight: 48)
                    .contentShape(.rect)
            }
            .buttonStyle(GlassPressStyle())
            .accessibilityLabel(item.isDone ? "Not done" : "Done")
            .accessibilityHidden(!canToggle)

            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white.opacity(item.isDone && !item.isHabit ? 0.6 : 1))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    detail
                }
                .padding(.leading, 12)
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(habit == nil ? item.spoken(today: today) : "\(item.title), habit")
            .accessibilityAddTraits(.isButton)
        }
    }

    private var canToggle: Bool { item.kind == .once && !item.isHabit }

    @ViewBuilder
    private var detail: some View {
        if let habit {
            HabitStatusLine(habit: habit, selectedDate: today, isPastDay: false)
        } else if let words = item.line(today: today, isNext: isNext) {
            Text(words)
                .font(.subheadline)
                .foregroundStyle(item.pace.isBehind ? AnyShapeStyle(AppColors.warning) : isNext ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(.secondary))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .contentTransition(.numericText())
        }
    }
}

/// Folds a goal's steps away, turning as it does.
struct FoldButton: View {
    let isOpen: Bool
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.down")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.secondary)
                .rotationEffect(.degrees(isOpen ? 180 : 0))
                .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isOpen ? "Hide the steps to \(title)" : "Show the steps to \(title)")
    }
}
