import SwiftUI

/// A short sheet on the panel.
struct SheetPage<Content: View>: View {
    var detents: Set<PresentationDetent>
    @ViewBuilder var content: Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) { content }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 30)
                .padding(.bottom, 12)
                .frame(maxWidth: Metrics.column)
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .modifier(SheetGround())
        .panel()
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : detents)
        .presentationDragIndicator(.visible)
    }
}
