import SwiftData
import SwiftUI

/// Add or edit a habit. A new one fills itself in from its name ("Read 20 min" picks
/// the book and a 20 minute timer), so typing it and Return is enough. Every field is
/// in a `HabitDraft`, written on save.
struct AddHabitView: View {
    var habit: Habit?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(HealthKitService.self) private var health

    @State private var draft = HabitDraft()
    @State private var original = HabitDraft()
    @State private var didLoad = false
    @State private var isDiscarding = false
    @State private var isSaving = false
    /// Other habits' usual log times, for a new habit's suggested reminder.
    @State private var routine: [(title: String, minute: Int)]?
    /// The icon and plan as the typed name last set them (`HabitDraft.follow`).
    @State private var named = HabitDraft()
    @FocusState private var isNaming: Bool

    private var isDirty: Bool { draft != original && !isSaving }

    var body: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    Image(systemName: draft.symbol)
                        .font(.title3).foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color(hex: draft.colorHex), in: .rect(cornerRadius: 9, style: .continuous))
                        .accessibilityHidden(true)
                    TextField("Habit name", text: $draft.title)
                        .focused($isNaming)
                        .submitLabel(.done)
                        // The name fills in the rest, so Return adds a new habit.
                        .onSubmit { if habit == nil { save() } }
                }
                NavigationLink("Icon and color") { HabitLookPicker(draft: $draft) }
            } footer: {
                if habit == nil { Text("\u{201C}Read 20 min\u{201D} or \u{201C}Gym 3 times a week\u{201D} fills in the rest.") }
            }
            HabitPlanSection(draft: $draft)
            HabitReminderSection(draft: $draft, routine: routine)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(habit == nil ? "New habit" : "Edit habit")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isDirty)
        .toolbar {
            if isDirty { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { isDiscarding = true } } }
            ToolbarItem(placement: .confirmationAction) { Button(habit == nil ? "Add" : "Save", action: save).disabled(!draft.canSave) }
        }
        .alert("Discard your changes?", isPresented: $isDiscarding) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .onAppear(perform: load)
        .onChange(of: draft.title, followName)
    }

    /// A new habit's icon and plan follow its name, until the person picks their own.
    private func followName() {
        guard habit == nil, didLoad else { return }
        var next = draft
        next.follow(HabitGuess.read(draft.title), named: &named, base: original)
        if next != draft { draft = next }
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        if let habit {
            draft = HabitDraft(habit: habit)
        } else {
            let existing = (try? modelContext.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
            draft.colorHex = HabitDraft.freshColor(after: existing.map(\.colorHex))
            routine = existing.compactMap { other in other.usualLogMinute.map { (other.title, $0) } }
            named = draft
            Task {
                try? await Task.sleep(for: .milliseconds(400))
                isNaming = true
            }
        }
        original = draft
    }

    private func save() {
        guard draft.canSave, !isSaving else { return }
        isSaving = true
        Task {
            // Asked over this page: once it closes, the Health prompt has nowhere to show.
            if draft.kind == .health || draft.kind == .workout {
                try? await health.requestAuthorization(for: draft.kind == .health ? [draft.source] : [], workouts: draft.kind == .workout)
            }
            if let habit {
                draft.apply(to: habit)
            } else {
                let places = ((try? modelContext.fetch(FetchDescriptor<Habit>())) ?? []).map(\.sortOrder)
                var new = draft
                new.title = draft.newTitle(named: named)
                modelContext.insert(new.makeHabit(sortOrder: (places.max() ?? -1) + 1))
            }
            try? modelContext.save()
            WorkoutWatch.sync()
            Haptics.success()
            dismiss()
        }
    }
}
