import SwiftUI

/// Once, or one to seven times a week.
struct PerWeekPicker: View {
    @Binding var perWeek: Int
    var allowsOnce = true

    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Times a week")
                .font(.face(.tiny))
                .foregroundStyle(palette.quiet)
                .accessibilityHidden(true)
            if typeSize.isAccessibilitySize {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 6) { days }
            } else {
                HStack(spacing: 0) { days }
            }
            if allowsOnce {
                choice(0, "Just once")
            }
        }
    }

    private var days: some View {
        ForEach(1...7, id: \.self) { count in
            choice(count, "\(count)")
        }
    }

    private func choice(_ value: Int, _ words: String) -> some View {
        let isOn = perWeek == value
        return Button {
            perWeek = value
            Haptics.tick()
        } label: {
            Text(words)
                .font(.face(.body))
                .foregroundStyle(isOn ? palette.panel : palette.ink)
                .padding(.horizontal, value == 0 ? 16 : 0)
                .frame(minWidth: Metrics.touch, minHeight: Metrics.touch)
                .background { Capsule().fill(isOn ? palette.ink : .clear) }
                .frame(maxWidth: value == 0 ? nil : .infinity)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(value == 0 ? words : "\(value) a week")
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
