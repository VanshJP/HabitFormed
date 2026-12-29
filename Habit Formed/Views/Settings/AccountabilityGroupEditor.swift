import SwiftUI

/// One friend or group chat: a name and who is in it. People come from the
/// system contact picker, which needs no Contacts permission, or from a
/// number or email typed in.
struct AccountabilityGroupEditor: View {
    let group: AccountabilityGroup?
    let onSave: (AccountabilityGroup) -> Void
    var onDelete: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var members: [AccountabilityGroup.Member]
    @State private var typed = ""
    @State private var confirmsDelete = false

    init(group: AccountabilityGroup?, onSave: @escaping (AccountabilityGroup) -> Void, onDelete: (() -> Void)? = nil) {
        self.group = group
        self.onSave = onSave
        self.onDelete = onDelete
        _name = State(initialValue: group?.name ?? "")
        _members = State(initialValue: group?.members ?? [])
    }

    private var typedHandle: String { typed.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            PageScrollView {
                VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                    Panel {
                        ForEach(members) { member in
                            MemberRow(member: member) { members.removeAll { $0.id == member.id } }
                        }
                        Button(action: pickContact) {
                            Label("Pick from Contacts", systemImage: "person.crop.circle.badge.plus")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget, alignment: .leading)
                                .padding(.horizontal, RowLayout.horizontalPadding)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(RowPressStyle())
                        typedRow
                    }
                    if !members.isEmpty || !name.isEmpty {
                        Panel {
                            SettingsRow("Call it", icon: "tag") {
                                TextField("", text: $name, prompt: Text(suggestedName).foregroundStyle(.white.opacity(0.4)))
                                    .multilineTextAlignment(.trailing)
                                    .frame(maxWidth: 200)
                                    .accessibilityLabel("Name")
                            }
                        }
                    }
                    if onDelete != nil {
                        Button("Delete") { confirmsDelete = true }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppColors.error)
                            .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
                    }
                }
                .padding(.top, 8)
                .pageContentInsets()
            }
            .scrollDismissesKeyboard(.interactively)
            .background { AppBackground(style: .subtle) }
            .safeAreaBar(edge: .bottom) {
                GlassButton(title: "Save", style: .primary, size: .large, fullWidth: true, action: save)
                    .disabled(members.isEmpty && typedHandle.isEmpty)
                    .pinnedBar()
            }
            .navigationTitle(group == nil ? "Add friend or group" : "Edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .close) { dismiss() }
                }
            }
            .alert("Delete this \(members.count > 1 ? "group" : "friend")?", isPresented: $confirmsDelete) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) {
                    Haptics.warning()
                    onDelete?()
                    dismiss()
                }
            } message: {
                Text("Only the shortcut goes. Your messages stay")
            }
        }
        .presentationDetents([.large])
        .presentationBackground { AppBackground(style: .subtle) }
    }

    // MARK: - Rows

    private var typedRow: some View {
        HStack {
            TextField("", text: $typed, prompt: Text("Or type a number or email").foregroundStyle(.white.opacity(0.4)))
                .font(.subheadline)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(addTyped)
                .accessibilityLabel("Number or email")
            if !typedHandle.isEmpty {
                Button("Add", action: addTyped).buttonStyle(.textLink)
            }
        }
        .frame(minHeight: AppLayout.minHitTarget)
        .padding(.horizontal, RowLayout.horizontalPadding)
    }

    // MARK: - Actions

    /// "Alex", or "Alex, Sam" for a few.
    private var suggestedName: String {
        members.isEmpty ? "Name" : members.prefix(3).map(\.name).joined(separator: ", ")
    }

    private func pickContact() {
        Haptics.light()
        ContactPickerCoordinator.shared.present { pickedName, pickedHandle in
            add(name: pickedName, handle: pickedHandle.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    private func addTyped() {
        add(name: "", handle: typedHandle)
        typed = ""
    }

    private func add(name: String, handle: String) {
        guard !handle.isEmpty, !members.contains(where: { $0.handle == handle }) else { return }
        Haptics.selection()
        members.append(AccountabilityGroup.Member(name: name.isEmpty ? handle : name, handle: handle))
    }

    private func save() {
        // A number typed but not added yet is meant too.
        if !typedHandle.isEmpty { addTyped() }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        Haptics.success()
        onSave(AccountabilityGroup(id: group?.id ?? UUID(), name: trimmed.isEmpty ? suggestedName : trimmed, members: members))
        dismiss()
    }
}
