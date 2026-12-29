import SwiftUI
import UIKit

/// Where the card goes, always in reach at the sheet's foot: your people and
/// the quick ways out as one row of circles, then Share for everywhere else.
/// While a note is typed the circles make room for the card.
struct ReportSendBar: View {
    let groups: [AccountabilityGroup]
    let onManageGroups: () -> Void
    let render: () -> UIImage?

    private enum Quick { case copied, saved }

    /// What just worked, said by its own circle for a moment.
    @State private var finished: Quick?
    @State private var photosAreOff = false
    @State private var isTyping = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 14) {
            if !isTyping { rail.transition(.opacity) }
            GlassButton(title: "Share", icon: "square.and.arrow.up", style: .primary, size: .large, fullWidth: true) {
                send { SharePresenter.present(image: $0) }
            }
        }
        .pinnedBar()
        .readableColumn()
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withMotion(AppMotion.settle) { isTyping = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withMotion(AppMotion.settle) { isTyping = false }
        }
        .alert("Photos is off for Habit Formed", isPresented: $photosAreOff) {
            Button("Open Settings") { URL(string: UIApplication.openSettingsURLString).map { openURL($0) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Allow it to add photos, then save the card again.")
        }
        .task(id: finished) {
            guard finished != nil, (try? await Task.sleep(for: .seconds(2))) != nil else { return }
            finished = nil
        }
    }

    private var rail: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 6) {
                ForEach(groups) { group in
                    SendCircle(title: group.name, label: "Text \(group.name)", face: group.members.count > 1 ? .symbol("person.2.fill") : .letter(group.name), isPerson: true) {
                        send { text($0, to: group.handles) }
                    }
                }
                SendCircle(title: groups.isEmpty ? "Add friend" : "People", label: groups.isEmpty ? "Save a friend or group" : "Change your people", face: .symbol("person.badge.plus")) {
                    Haptics.light()
                    onManageGroups()
                }
                if MessageComposer.canSend {
                    SendCircle(title: "Messages", face: .symbol("message.fill")) { send { text($0, to: []) } }
                }
                SendCircle(title: finished == .copied ? "Copied" : "Copy", face: .symbol(finished == .copied ? "checkmark" : "doc.on.doc")) {
                    send(quietly: true) { UIPasteboard.general.image = $0; finish(.copied) }
                }
                SendCircle(title: finished == .saved ? "Saved" : "Save", face: .symbol(finished == .saved ? "checkmark" : "arrow.down.to.line")) {
                    send(quietly: true) { image in
                        Task { await PhotoSaver.save(image) ? finish(.saved) : (photosAreOff = true) }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .contentMargins(.horizontal, AppLayout.pageHorizontal, for: .scrollContent)
        .padding(.horizontal, -AppLayout.pageHorizontal)
        .defaultScrollAnchor(.center, for: .alignment)
    }

    private func send(quietly: Bool = false, _ go: (UIImage) -> Void) {
        guard let image = render() else { return }
        if !quietly { Haptics.medium() }
        go(image)
    }

    private func finish(_ quick: Quick) {
        Haptics.success()
        finished = quick
    }

    /// Straight into Messages, or the share sheet on a device without it.
    private func text(_ image: UIImage, to people: [String]) {
        if MessageComposer.canSend {
            MessageComposer.shared.present(image: image, recipients: people)
        } else {
            SharePresenter.present(image: image)
        }
    }
}

/// One way out: a circle of glass with its name under it.
private struct SendCircle: View {
    enum Face: Equatable {
        case symbol(String)
        case letter(String)
    }

    let title: String
    var label: String?
    let face: Face
    var isPerson = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Group {
                    switch face {
                    case .symbol(let name):
                        Image(systemName: name)
                            .font(.body.weight(.semibold))
                            .contentTransition(.symbolEffect(.replace))
                    case .letter(let name):
                        Text(name.prefix(1).uppercased()).font(.title3.weight(.bold))
                    }
                }
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .controlChrome(in: Circle(), tint: isPerson ? AppColors.brandBright.opacity(0.45) : nil)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }
            .frame(width: 72)
            .contentShape(.rect)
            .motion(AppMotion.snap, value: face)
        }
        .buttonStyle(GlassPressStyle())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityLabel(label ?? title)
    }
}
