import SwiftUI

/// Your friends, each a circle to press: one tap and the card is in Messages
/// with their name on it. The last one adds someone.
struct ChatRow: View {
    var chats: [Chat]
    var send: (Chat) -> Void
    var add: () -> Void
    var remove: (Chat) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 4) {
                ForEach(chats) { chat in
                    circle(chat.name, label: "Text \(chat.name)") { send(chat) } face: {
                        if chat.people.count > 1 { Image(systemName: "person.2.fill").font(.system(size: 19)) } else { Text(chat.name.prefix(1).uppercased()) }
                    }
                    .contextMenu {
                        Button("Remove \(chat.name)", systemImage: "trash", role: .destructive) { remove(chat) }
                    }
                }
                circle(chats.isEmpty ? "Add a friend" : "Add", label: "Add a friend", action: add) {
                    Image(systemName: "plus").font(.system(size: 20, weight: .medium))
                }
            }
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .contentMargins(.horizontal, Metrics.margin, for: .scrollContent)
        .defaultScrollAnchor(.center, for: .alignment)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func circle(_ name: String, label: String, action: @escaping () -> Void, @ViewBuilder face: () -> some View) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                face()
                    .font(.system(size: 21, weight: .semibold))
                    .frame(width: 54, height: 54)
                    .background(palette.panel, in: .circle)
                Text(name).font(.face(.tiny)).foregroundStyle(palette.quiet).lineLimit(1)
            }
            .frame(width: 84)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
