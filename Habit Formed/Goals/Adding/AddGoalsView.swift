import PhotosUI
import SwiftUI

/// Everything wanted, a line each: typed, pasted, said, or read from a photo of a
/// sheet. Under each is what it will be, and one button adds them all.
struct AddGoalsView: View {
    var said: Wishes?

    @State private var model = AddGoals()
    @State private var photo: PhotosPickerItem?
    @FocusState private var typing: UUID?
    @Environment(Notices.self) private var notices
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(model.drafts) { draft in
                        DraftRow(draft: draft, isLast: draft.id == model.drafts.last?.id) { model.tidy(draft).map { typing = $0 } }
                            .focused($typing, equals: draft.id)
                            .deleteDisabled(draft.id == model.drafts.last?.id)
                    }
                    .onDelete { model.drafts.remove(atOffsets: $0) }
                    if model.isReading {
                        HStack(spacing: 10) { ProgressView(); Text("Reading").foregroundStyle(.secondary) }
                    }
                } footer: {
                    Text(model.trouble ?? "What you do every week goes on Today. Everything else goes here.")
                }
                Section {
                    PhotosPicker(selection: $photo, matching: .images) { Label("Read a photo of a list", systemImage: "photo") }
                    Button(model.ear.isListening ? model.ear.words.isEmpty ? "Listening" : model.ear.words : "Say it", systemImage: model.ear.isListening ? "waveform" : "mic") {
                        Task { await model.listen() }
                    }
                }
                .disabled(model.isReading)
            }
            .navigationTitle("Add goals")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(model.ready.count > 1 ? "Add \(model.ready.count)" : "Add", action: add).disabled(model.ready.isEmpty || model.isReading)
                }
            }
        }
        .onChange(of: photo) {
            guard let photo else { return }
            Task { if let data = try? await photo.loadTransferable(type: Data.self) { await model.read(data) } }
        }
        .onAppear(perform: begin)
    }

    /// A sheet can appear more than once, and is filled once.
    private func begin() {
        guard model.ready.isEmpty else { return }
        if let said { return model.put(said.goals) }
        if let words = Demo.words { model.put(words.split(separator: "|").map(String.init)) }
        if let path = Demo.photo, let data = FileManager.default.contents(atPath: path) { Task { await model.read(data) } }
        if Demo.opens == nil { typing = model.drafts.last?.id }
    }

    private func add() {
        let asksHealth = model.ready.contains { $0.health != nil }
        let message = Adding.add(model.ready)
        Haptics.success()
        dismiss()
        notices.say(message, icon: "checkmark.circle.fill")
        if asksHealth { Task { await HealthWatch.allow() } }
    }
}

private struct DraftRow: View {
    @Bindable var draft: GoalDraft
    var isLast: Bool
    /// Its words changed.
    var changed: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            TextField(isLast ? "Read 20 books" : "", text: $draft.text, axis: .vertical).accessibilityLabel("Goal").onChange(of: draft.text, changed)
            if !draft.fact.isEmpty { Text(draft.fact).font(.footnote).foregroundStyle(.secondary) }
            if draft.isFromNow, let number = draft.plan?.number {
                HStack {
                    Text(number.question).font(.footnote)
                    TextField("0", text: $draft.now).keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                }
            }
        }
    }
}

/// The lines, and what fills them. There is always an empty one at the end.
@Observable
final class AddGoals {
    var drafts = [GoalDraft()]
    let ear = Ear()
    private(set) var isReading = false
    private(set) var trouble: String?

    var ready: [GoalDraft] { drafts.filter(\.isReady) }

    func put(_ lines: [String]) {
        drafts.removeAll { $0.text.trimmed.isEmpty }
        drafts += lines.map { GoalDraft($0) } + [GoalDraft()]
    }

    /// Return goes to the next line, and a list that was pasted is a line each.
    /// The one to type in next, when that changes.
    func tidy(_ draft: GoalDraft) -> UUID? {
        guard let i = drafts.firstIndex(where: { $0.id == draft.id }) else { return nil }
        let isMany = draft.text.contains(where: \.isNewline)
        if isMany {
            let lines = SheetLines.list(draft.text)
            draft.text = lines.first ?? draft.text.trimmed
            drafts.insert(contentsOf: lines.dropFirst().map { GoalDraft($0) }, at: i + 1)
        }
        if drafts.last?.text.trimmed.isEmpty == false { drafts.append(GoalDraft()) }
        return isMany ? drafts.last?.id : nil
    }

    func read(_ photo: Data) async {
        (isReading, trouble) = (true, nil)
        let before = drafts.count
        for await line in SheetReader.goals(in: photo) { drafts.insert(GoalDraft(line), at: drafts.count - 1) }
        if drafts.count == before { trouble = "No goals found in that photo." }
        isReading = false
    }

    func listen() async {
        guard !ear.isListening else { return ear.stop() }
        trouble = nil
        WishModel.prewarm()
        guard let said = await ear.listen(vocabulary: [], isGoal: true), !said.isEmpty else {
            if ear.state == .denied { trouble = "Turn on the microphone in Settings to say it." } else if ear.state == .unavailable { trouble = "Nothing can be heard here, so type it." }
            return
        }
        isReading = true
        if let wishes = await Voice.hear(said, mode: .newGoal).wishes { put(wishes.goals) }
        isReading = false
    }
}
