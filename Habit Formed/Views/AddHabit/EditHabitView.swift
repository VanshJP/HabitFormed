import SwiftUI
import SwiftData

/// Edits a habit, as a few plain questions: the name (with its icon and
/// color folded away), how you log it, how often, and a reminder. New habits
/// come from the add box (`AddPanel`), never from here. A page pushed like
/// History and Settings; with changes made, back asks first and swiping back
/// is off. Every field lives in a `HabitDraft` that is written on save.
struct EditHabitView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(HealthKitService.self) private var health

    let habit: Habit

    @State private var draft = HabitDraft()
    @State private var original = HabitDraft()
    @State private var didLoad = false
    @State private var confirmDiscard = false
    @State private var isSaving = false
    @State private var showLook = false
    /// Other habits' usual log times, for a first reminder's suggested time.
    @State private var routine: [(title: String, minute: Int)]?
    @FocusState private var nameFocused: Bool

    private var isDirty: Bool { draft != original }

    var body: some View {
        PageScrollView {
            VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                nameCard
                HabitTrackSection(draft: $draft)
                HabitScheduleSection(draft: $draft)
                HabitReminderSection(draft: $draft, routine: routine)
            }
            .padding(.horizontal, AppLayout.pageHorizontal)
            .padding(.bottom, AppLayout.pageBottom)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { AppBackground(style: .subtle) }
        .safeAreaBar(edge: .bottom) {
            GlassButton(title: "Save changes", style: .primary, size: .large, fullWidth: true, action: save)
                .disabled(!draft.canSave)
                .pinnedBar()
        }
        .pageTopBar("Edit habit", back: isDirty && !isSaving ? { confirmDiscard = true } : nil)
        .alert("Discard your changes?", isPresented: $confirmDiscard) {
            Button("Discard changes", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .onAppear(perform: load)
    }

    // MARK: - Name

    /// The name beside its glyph, and under it the icon and color, folded
    /// away until asked for (the glyph opens them too).
    private var nameCard: some View {
        Panel {
            HStack(spacing: 14) {
                Button(action: toggleLook) {
                    IconChip(icon: draft.symbol, tint: Color(hex: draft.colorHex), size: 36)
                        .motion(AppMotion.snap, value: draft.symbol)
                        .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Icon and color")

                TextField(
                    "",
                    text: $draft.title,
                    prompt: Text("Habit name").foregroundStyle(.white.opacity(0.4))
                )
                .font(.headline)
                .foregroundStyle(.white)
                .focused($nameFocused)
                .submitLabel(.done)
                .inputWell(isFocused: nameFocused)
            }
            // The glyph's 44pt hit area overhangs it by 4, so its box starts
            // on the card's inner line like the rows below.
            .padding(.leading, AppLayout.tilePadding - 4)
            .padding(.trailing, AppLayout.tilePadding)
            .padding(.vertical, 10)

            Button(action: toggleLook) {
                HStack {
                    Text("Icon and color")
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .rotationEffect(.degrees(showLook ? 180 : 0))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, AppLayout.tilePadding)
                .frame(minHeight: AppLayout.minHitTarget)
                .contentShape(.rect)
            }
            .buttonStyle(RowPressStyle())
            .accessibilityLabel(showLook ? "Hide icon and color" : "Show icon and color")

            if showLook {
                HabitLookPicker(draft: $draft)
            }
        }
    }

    private func toggleLook() {
        Haptics.light()
        withMotion(AppMotion.settle) { showLook.toggle() }
    }

    // MARK: - Actions

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        draft = HabitDraft(habit: habit)
        // A time already set never moves, so only a first reminder is offered one.
        if !habit.reminderEnabled {
            let others = (try? modelContext.fetch(FetchDescriptor<Habit>())) ?? []
            routine = others.filter { $0.id != habit.id }.compactMap { other in other.usualLogMinute.map { (other.title, $0) } }
        }
        original = draft
    }

    private func save() {
        guard draft.canSave, !isSaving else { return }
        isSaving = true
        Task {
            // Ask for Health while this page is up, before the habit reads it: once
            // the page starts closing, the prompt has nowhere to show.
            if draft.kind == .health { try? await health.requestAuthorization(for: [draft.source]) }
            draft.apply(to: habit)
            try? modelContext.save()
            Haptics.success()
            dismiss()
        }
    }
}
