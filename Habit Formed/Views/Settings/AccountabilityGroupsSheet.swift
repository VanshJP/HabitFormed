import SwiftUI

/// The friends and group chats a report can be sent to in one tap. Each one
/// is a chip over the send page's Share button.
struct AccountabilityGroupsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppPreferences.accountabilityGroups) private var groupsRaw = ""

    @State private var editingGroup: AccountabilityGroup?
    @State private var isCreating = false

    private var groups: [AccountabilityGroup] {
        AccountabilityGroupStore.decode(groupsRaw)
    }

    var body: some View {
        NavigationStack {
            PageScrollView {
                VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                    if groups.isEmpty {
                        EmptyStateCard(
                            icon: "message.fill",
                            title: "Who keeps you going?",
                            message: "Save a friend or a group chat once, then send them any report in one tap",
                            buttonTitle: "Add friend or group",
                            buttonAction: { Haptics.light(); isCreating = true }
                        )
                        .padding(.top, 12)
                    } else {
                        Panel {
                            ForEach(groups) { group in
                                Button {
                                    Haptics.light()
                                    editingGroup = group
                                } label: {
                                    ListRowLabel(
                                        icon: group.members.count > 1 ? "person.3.fill" : "person.fill",
                                        tint: AppColors.primary,
                                        title: group.name,
                                        subtitle: group.summary
                                    )
                                }
                                .buttonStyle(RowPressStyle())
                            }
                        }

                        GlassButton(
                            title: "Add friend or group",
                            icon: "plus",
                            style: .primary,
                            size: .large,
                            fullWidth: true
                        ) {
                            Haptics.light()
                            isCreating = true
                        }
                    }
                }
                .padding(.top, 8)
                .pageContentInsets()
            }
            .background { AppBackground(style: .subtle) }
            .navigationTitle("Friends and groups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .close) { dismiss() }
                }
            }
            .sheet(isPresented: $isCreating) {
                AccountabilityGroupEditor(group: nil) { saved in
                    var updated = groups
                    updated.append(saved)
                    groupsRaw = AccountabilityGroupStore.encode(updated)
                }
            }
            .sheet(item: $editingGroup) { group in
                AccountabilityGroupEditor(
                    group: group,
                    onSave: { saved in
                        var updated = groups
                        if let index = updated.firstIndex(where: { $0.id == saved.id }) {
                            updated[index] = saved
                        }
                        groupsRaw = AccountabilityGroupStore.encode(updated)
                    },
                    onDelete: {
                        var updated = groups
                        updated.removeAll { $0.id == group.id }
                        groupsRaw = AccountabilityGroupStore.encode(updated)
                    }
                )
            }
        }
        .presentationDetents([.large])
        .presentationBackground { AppBackground(style: .subtle) }
    }
}
