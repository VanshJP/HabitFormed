import SwiftUI

/// The days a reminder keeps to, as the person's week runs. None picked is every day.
struct ReminderDaysPicker: View {
    @Binding var days: Set<Int>

    var body: some View {
        HStack(spacing: 0) {
            ForEach(ReminderDays.weekOrder(), id: \.self) { day in
                let isOn = days.contains(day)
                Button {
                    Haptics.selection()
                    if isOn { days.remove(day) } else { days.insert(day) }
                } label: {
                    Text(Calendar.current.veryShortWeekdaySymbols[day - 1])
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(isOn ? .white : .primary)
                        .frame(width: 34, height: 34)
                        .background(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(AppColors.track), in: .circle)
                        .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Calendar.current.weekdaySymbols[day - 1])
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }
}
