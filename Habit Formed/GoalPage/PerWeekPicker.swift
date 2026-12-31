import SwiftUI

/// Just once, or so many times a week. "Once" beside "1" would
/// be two words for the same answer.
struct PerWeekPicker: View {
    @Binding var perWeek: Int
    var allowsOnce = true

    /// How often it was, to go back to from "Just once".
    @State private var last = 1
    @Environment(\.palette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if allowsOnce {
                // Side by side while they fit.
                let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 4))
                row {
                    choice("Just once", isOn: perWeek == 0) { if perWeek > 0 { (last, perWeek) = (perWeek, 0) } }
                    choice("Times a week", isOn: perWeek > 0) { if perWeek == 0 { perWeek = last } }
                }
            }
            if perWeek > 0 || !allowsOnce {
                if !allowsOnce {
                    Text("Times a week")
                        .font(.face(.tiny))
                        .foregroundStyle(palette.quiet)
                        .accessibilityHidden(true)
                }
                if typeSize.isAccessibilitySize {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 6) { times }
                } else {
                    HStack(spacing: 0) { times }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var times: some View {
        ForEach(1...7, id: \.self) { count in
            choice("\(count)", isOn: perWeek == count) { perWeek = count }
                .frame(maxWidth: .infinity)
                .accessibilityLabel("\(count) a week")
        }
    }

    private func choice(_ words: String, isOn: Bool, pick: @escaping () -> Void) -> some View {
        Button {
            pick()
            Haptics.tick()
        } label: {
            Text(words)
                .font(.face(.body))
                .foregroundStyle(isOn ? palette.panel : palette.ink)
                .fixedSize()
                .padding(.horizontal, words.count > 1 ? 14 : 0)
                .frame(minWidth: 38, minHeight: 38)
                .background { Capsule().fill(isOn ? palette.ink : .clear) }
                .frame(minHeight: Metrics.touch)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
