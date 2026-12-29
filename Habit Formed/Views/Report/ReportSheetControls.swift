import SwiftUI

// MARK: - Scope

/// Day, Week or Year: which card the sheet makes. One capsule of glass,
/// the picked one a solid white pill that glides to the next.
struct ReportScopePicker: View {
    @Binding var scope: ReportScope

    var body: some View {
        let scopes = ReportScope.allCases
        let index = CGFloat(scopes.firstIndex(of: scope) ?? 0)
        HStack(spacing: 0) {
            ForEach(scopes) { item in
                let isSelected = item == scope
                Button {
                    guard !isSelected else { return }
                    Haptics.selection()
                    scope = item
                } label: {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? AnyShapeStyle(AppColors.inkOnLight) : AnyShapeStyle(.secondary))
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .background(alignment: .leading) {
            GeometryReader { proxy in
                let segment = proxy.size.width / CGFloat(scopes.count)
                Capsule()
                    .fill(AppColors.solidWhite)
                    .frame(width: segment, height: proxy.size.height)
                    .offset(x: segment * index)
                    .motion(AppMotion.slide, value: index)
            }
        }
        .padding(4)
        .controlChrome(in: Capsule())
    }
}

// MARK: - Theme

/// The card's theme as a rail of swatches. Every card shares one stored
/// theme, so a week's recap and the year look like the days they sum up.
struct ReportThemeRow: View {
    @Binding var themeRaw: String
    @Environment(\.appCanvas) private var canvas

    var body: some View {
        SwatchRail(
            items: ReportTheme.allCases,
            selection: Binding(
                get: { ReportTheme(rawValue: themeRaw) ?? .app },
                set: { themeRaw = $0.rawValue }
            ),
            name: \.displayName
        ) { theme in
            ReportCanvas(look: theme.look(appLook: canvas.look), paper: theme.paperColor)
        }
    }
}

// MARK: - Edit

/// Opens and closes the studio. The look is set ahead of time (Settings,
/// Report style), so sending needs none of it.
struct ReportEditButton: View {
    @Binding var isEditing: Bool

    var body: some View {
        // Done is the system's confirm, the glass check that pairs with the
        // sheet's close.
        if isEditing {
            Button(role: .confirm) { toggle() }
                .tint(.white)
                .accessibilityLabel("Done editing the card")
        } else {
            Button("Edit") { toggle() }
                .accessibilityLabel("Edit the card")
        }
    }

    private func toggle() {
        Haptics.light()
        withMotion(AppMotion.settle) { isEditing.toggle() }
    }
}
