import SwiftUI
import SwiftData

/// The glyph and color, from the same picker a habit uses.
struct GoalLookSheet: View {
    let goal: YearGoal
    @Environment(\.dismiss) private var dismiss
    @State private var draft = HabitDraft()

    var body: some View {
        NavigationStack {
            PageScrollView {
                Panel { HabitLookPicker(draft: $draft) }.pageContentInsets()
            }
            .navigationTitle("Icon and color")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(role: .confirm) { dismiss() }.tint(.white) } }
        }
        .presentationBackground { AppBackground(style: .subtle) }
        .onAppear {
            draft.symbol = goal.symbol
            draft.colorHex = goal.colorHex
        }
        .onChange(of: draft) {
            goal.symbol = draft.symbol
            goal.colorHex = draft.colorHex
        }
    }
}

/// The number, how it stands, and the climb to its day.
struct GoalHero: View {
    let item: GoalItem
    let plan: YearPlan
    let today: Date

    var body: some View {
        let value = item.headline
        let isNumbered = hasNumber && !value.number.isEmpty
        VStack(alignment: .leading, spacing: 4) {
            if isNumbered {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(value.number)
                        .font(.displayNumeral)
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(value: item.current))
                        .motion(AppMotion.snap, value: item.current)
                    Text(value.of)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            }
            if let status = hasNumber ? item.standing(today: today) : item.status(today: today) {
                Text(status)
                    .font(isNumbered ? .headline : .title.bold())
                    .foregroundStyle(item.isDone ? AppColors.success : item.pace.isBehind ? AppColors.warning : .white)
                    .contentTransition(.interpolate)
            }
            if hasNumber {
                GoalClimb(item: item, steps: plan.datedSteps(under: item.id), nextID: plan.next(under: item.id),
                          until: item.date ?? GoalMath.yearInterval(plan.year).end, today: today)
                    .padding(.top, 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spoken(today: today))
    }

    /// Something to do once, with no steps, is only its day.
    private var hasNumber: Bool { item.kind != .once || item.stepCount > 0 }
}
