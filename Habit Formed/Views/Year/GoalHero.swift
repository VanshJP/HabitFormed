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
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button(role: .confirm) { dismiss() } } }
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


/// The number, how it stands, and a bar with a tick where today would be on
/// an even pace.
struct GoalHero: View {
    let item: BoardItem
    let today: Date

    var body: some View {
        let value = item.value
        VStack(alignment: .leading, spacing: 4) {
            if item.kind != .once {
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
            Text(item.status(today: today))
                .font(item.kind == .once ? .title.bold() : .headline)
                .foregroundStyle(item.isDone ? AppColors.success : item.pace.isBehind ? AppColors.warning : .white)
                .contentTransition(.interpolate)
            if item.kind != .once {
                bar.padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(item.spoken(today: today))
    }

    private var bar: some View {
        MeterBar(fraction: item.fill, color: item.color.glyphTone, height: 10)
            .motion(AppMotion.settle, value: item.fill)
            .overlay {
                if let expected = item.expected {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(.white)
                            .frame(width: 2.5, height: 18)
                            .position(x: proxy.size.width * expected, y: proxy.size.height / 2)
                    }
                }
            }
            .padding(.vertical, 4)
    }
}
