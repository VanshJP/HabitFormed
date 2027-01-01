import SwiftUI

/// What is behind Today and the goals, each as small as a stamp.
struct BackdropPicker: View {
    @AppStorage(AppPreferences.backdrop) private var picked = Backdrop.standard

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                ForEach(Backdrop.allCases) { backdrop in
                    Button {
                        Haptics.selection()
                        picked = backdrop
                    } label: { stamp(backdrop, isPicked: backdrop == picked) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(backdrop == picked ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .scrollIndicators(.hidden)
        .listRowInsets(EdgeInsets())
    }

    private func stamp(_ backdrop: Backdrop, isPicked: Bool) -> some View {
        VStack(spacing: 6) {
            BackdropArt(backdrop: backdrop)
                .frame(width: 176, height: 264)
                .scaleEffect(0.5)
                .frame(width: 88, height: 132)
                .clipShape(.rect(cornerRadius: 12, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color(.separator), lineWidth: 0.5) }
                .padding(4)
                .overlay { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.tint, lineWidth: 2.5).opacity(isPicked ? 1 : 0) }
            Text(backdrop.name).font(.footnote.weight(isPicked ? .semibold : .regular)).foregroundStyle(isPicked ? .primary : .secondary)
        }
        .contentShape(.rect)
    }
}
