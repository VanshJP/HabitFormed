import SwiftUI

/// The card at the top of a tree: the goal, how far it has got, and the climb
/// to its day with its steps along it. One with no steps yet is a row on a
/// card of its own.
struct GoalCrown: View {
    let item: GoalItem
    let steps: [GoalItem]
    let nextID: UUID?
    let isOpen: Bool
    let today: Date
    let onOpen: () -> Void
    let onToggle: () -> Void
    let onFold: () -> Void

    var body: some View {
        Group {
            if item.stepCount > 0 { full } else {
                GoalFace(item: item, today: today, onOpen: onOpen, onToggle: onToggle)
                    // The circle sits where the card's glyph would.
                    .padding(.leading, TreeLayout.page.trunk(1) - TreeLayout.page.node / 2)
                    .padding(.trailing, AppLayout.tilePadding)
                    .padding(.vertical, 8)
            }
        }
        .glassCard(tint: AppColors.identityTint(item.color))
    }

    private var full: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Button(action: onOpen) {
                    HStack(spacing: RowLayout.spacing) {
                        Image(systemName: item.symbol)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(item.color.glyphTone)
                            .dynamicTypeSize(...DynamicTypeSize.xLarge)
                            .frame(width: RowLayout.glyphColumn)
                        Text(item.title)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.spoken(today: today))
                FoldButton(isOpen: isOpen, title: item.title, action: onFold)
            }
            Button(action: onOpen) {
                VStack(alignment: .leading, spacing: 18) {
                    standing
                    GoalClimb(item: item, steps: steps, nextID: nextID, until: item.date ?? GoalMath.yearInterval(year).end, today: today)
                }
                .padding(.trailing, AppLayout.tilePadding)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHidden(true)
        }
        .padding(.leading, AppLayout.tilePadding)
        .padding(.top, 6)
        .padding(.bottom, 12)
    }

    private var year: Int { Calendar.current.component(.year, from: item.from) }

    /// "2,340 of 10k users" and how that stands, or the steps done. Large
    /// text puts one under the other.
    private var standing: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                count
                if !item.headline.number.isEmpty { Spacer(minLength: 8) }
                status
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) { count }
                status
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .motion(AppMotion.snap, value: item.current)
    }

    @ViewBuilder
    private var count: some View {
        let value = item.headline
        if !value.number.isEmpty {
            Text(value.number)
                .font(.system(.title3, design: .rounded, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: item.current))
            Text(value.of)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var status: some View {
        if let standing = item.standing(today: today) {
            Text(standing)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(item.isDone ? AnyShapeStyle(AppColors.success) : item.pace.isBehind ? AnyShapeStyle(AppColors.warning) : AnyShapeStyle(.white.opacity(0.85)))
                .contentTransition(.interpolate)
        }
    }
}
