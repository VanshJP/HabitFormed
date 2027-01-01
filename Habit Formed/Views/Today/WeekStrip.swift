import SwiftUI

/// Seven days as the page's date control. Each is its weekday and date inside a
/// ring that fills as the day's habits are logged, and closes green once all of
/// them are. The ring is the day's only count on Today.
struct WeekStrip: View {
    /// Seven summaries, oldest first.
    let summaries: [DaySummary]
    @Binding var selectedDate: Date

    @Environment(\.backdrop) private var backdrop
    @Environment(\.colorScheme) private var scheme

    private let ringSize: CGFloat = 44
    private let lineWidth: CGFloat = 3

    var body: some View {
        let selected = selectedDate.dayRange
        HStack(spacing: 0) {
            ForEach(summaries) { day in cell(day, isSelected: selected.contains(day.date)) }
        }
        .background { mark(at: summaries.firstIndex { selected.contains($0.date) }) }
        .background {
            // The drawing stays out of the rings, where the dates are.
            HStack(spacing: 0) {
                ForEach(summaries) { _ in Circle().fill(backdrop.tones(scheme).paper).frame(width: ringSize, height: ringSize).frame(maxWidth: .infinity) }
            }
        }
        // Larger text would push the letters out of the rings.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    /// One disc for the row, moved rather than drawn again, so it glides to the day
    /// that was tapped. None while the calendar holds a day the strip does not show.
    @ViewBuilder
    private func mark(at index: Int?) -> some View {
        if let index {
            GeometryReader { proxy in
                Circle()
                    .fill(backdrop.tones(scheme).card)
                    .frame(width: ringSize, height: ringSize)
                    .position(x: proxy.size.width / CGFloat(summaries.count) * (CGFloat(index) + 0.5), y: proxy.size.height / 2)
                    .motion(AppMotion.slide, value: index)
            }
        }
    }

    private func cell(_ day: DaySummary, isSelected: Bool) -> some View {
        Button {
            guard !isSelected else { return }
            Haptics.selection()
            selectedDate = day.date
        } label: {
            ZStack {
                ring(day)
                VStack(spacing: 0) {
                    Text(day.date.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(.secondary)
                    Text(day.date.formatted(.dateTime.day())).font(.subheadline.weight(isSelected ? .semibold : .regular).monospacedDigit())
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            .frame(width: ringSize, height: ringSize)
            .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label(day))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    /// A day that asked for nothing has no ring.
    @ViewBuilder
    private func ring(_ day: DaySummary) -> some View {
        if day.expected > 0 {
            ZStack {
                Circle().stroke(AppColors.track, lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: day.fraction)
                    .stroke(AppColors.progressColor(for: day.isPerfect ? 1 : day.fraction), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .opacity(day.done > 0 ? 1 : 0)
            }
            .padding(lineWidth / 2)
            .motion(AppMotion.settle, value: day.done)
        }
    }

    private func label(_ day: DaySummary) -> String {
        day.expected > 0 ? "\(day.date.relativeDayName), \(day.done) of \(day.expected) done" : "\(day.date.relativeDayName), nothing due"
    }
}
