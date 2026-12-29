import SwiftUI

/// One person in a friend or group, with a way to take them out.
struct MemberRow: View {
    let member: AccountabilityGroup.Member
    let onRemove: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(member.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if member.name != member.handle {
                    Text(member.handle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button {
                Haptics.undo()
                onRemove()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(member.name)")
        }
        .padding(.leading, RowLayout.horizontalPadding)
        .padding(.vertical, 4)
    }
}
