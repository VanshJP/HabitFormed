import SwiftUI

/// The capsule that follows a log: what just happened, and one word to take it
/// back. It leaves by itself, or at once when it is swiped up.
struct NoticeView: View {
    let notice: Notice
    let undo: () -> Void
    let dismiss: () -> Void

    @State private var pull: CGFloat = 0

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: notice.icon)
                .foregroundStyle(notice.tint)
                .accessibilityHidden(true)
            Text(notice.message)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            if notice.undo != nil {
                Button("Undo", action: undo)
                    .fontWeight(.semibold)
                    .frame(minWidth: AppLayout.minHitTarget, minHeight: AppLayout.minHitTarget)
                    .contentShape(.rect)
            }
        }
        .font(.subheadline)
        .padding(.leading, 16)
        .padding(.trailing, notice.undo == nil ? 16 : 10)
        .frame(minHeight: 48)
        .glassEffect(.regular.interactive(), in: .capsule)
        .offset(y: pull)
        .gesture(DragGesture(minimumDistance: 8).onChanged { pull = min($0.translation.height, 6) }.onEnded { drag in
            if drag.predictedEndTranslation.height < -30 { dismiss() } else { withMotion(AppMotion.snap) { pull = 0 } }
        })
        .task(id: notice.id) {
            guard !UIAccessibility.isVoiceOverRunning, (try? await Task.sleep(for: .seconds(notice.stays))) != nil else { return }
            dismiss()
        }
        .onAppear { AccessibilityNotification.Announcement(notice.message).post() }
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape, dismiss)
    }
}
