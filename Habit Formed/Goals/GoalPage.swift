import SwiftData
import SwiftUI

/// One goal: where it stands, the way to move it, and everything behind it.
struct GoalPage: View {
    @Bindable var goal: Goal

    @Environment(Notices.self) private var notices
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var asking: Climb?
    @State private var isDeleting = false
    @FocusState private var isNaming: Bool

    var body: some View {
        let climb = goal.climb, face = GoalFace(climb)
        List {
            Section {
                if face.shelf != .once || face.isDone { standing(climb, face) }
                action(climb, face)
            }
            Section {
                TextField("Goal", text: $title, axis: .vertical)
                    .focused($isNaming)
                    .submitLabel(.done)
                    .onChange(of: title) { if title.contains("\n") { title = title.replacing("\n", with: ""); isNaming = false } }
                    .onChange(of: isNaming) { if !isNaming { rename() } }
                Toggle("Due date", isOn: Binding { !goal.isUndated } set: { setDated($0) })
                if !goal.isUndated { DatePicker("By", selection: Binding { goal.summitOn } set: { goal.summitOn = $0; Store.didChange() }, displayedComponents: .date) }
                if HealthWatch.isAvailable, let health = goal.health ?? climb.number.flatMap({ Guide.health(in: goal.title, unit: $0.unit) }) {
                    Toggle("Read from Apple Health", isOn: Binding { goal.health != nil } set: { read(from: $0 ? health : nil) })
                }
            } footer: {
                if climb.number != nil { Text("Change the words to change the number to reach.") }
            }
            if face.shelf != .once { history(climb) }
            Section { Button("Delete goal", role: .destructive) { isDeleting = true } }
        }
        .navigationTitle(face.title)
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .overlay(alignment: .top) {
            if let notice = notices.current {
                NoticeView(notice: notice, undo: notices.undo) { notices.clear(notice.id) }.id(notice.id).transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .asksNumber($asking) { climb, value in Logbook.record(climb.id, value).map(notices.tell) }
        .alert("Delete this goal?", isPresented: $isDeleting) {
            Button("Delete", role: .destructive) { dismiss(); goal.delete() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This deletes \(goal.title) and its history.") }
        .onAppear { title = goal.title }
        .onDisappear { if isNaming { rename() } }
    }

    private func standing(_ climb: Climb, _ face: GoalFace) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(face.line).font(.title2.weight(.semibold)).monospacedDigit().contentTransition(.numericText())
            if face.shelf != .once { MeterBar(fraction: face.share, height: 6) }
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder private func action(_ climb: Climb, _ face: GoalFace) -> some View {
        switch face.act {
        case .add(let leg): Button(leg.title, systemImage: "plus") { press(leg) }
        case .today(let leg, let isDone):
            Button(isDone ? "Done today" : leg.title, systemImage: isDone ? "checkmark.circle.fill" : "circle") { if isDone { Logbook.uncheck(goal.id, leg: leg.id) } else { press(leg) } }
        case .once(let leg):
            Button(face.isDone ? "Mark as not done" : "Mark as done", systemImage: face.isDone ? "arrow.uturn.backward" : "checkmark") {
                if face.isDone { undoLast(leg) } else { press(leg) }
            }
        case .number: Button("Set the number", systemImage: "plusminus") { asking = climb }
        case .none where climb.isUnsaid:
            Text("Nothing in Apple Health yet").foregroundStyle(.secondary)
            Button("Set it yourself", systemImage: "plusminus") { asking = climb }
        case .none: EmptyView()
        }
        // Books read before they were counted here.
        if case .add = face.act, climb.number != nil { Button("Set the number", systemImage: "plusminus") { asking = climb } }
    }

    @ViewBuilder private func history(_ climb: Climb) -> some View {
        let steps = (goal.steps ?? []).sorted { $0.at > $1.at }, readings = (goal.readings ?? []).sorted { $0.at > $1.at }
        if let number = climb.number, !readings.isEmpty {
            Section("Numbers") {
                ForEach(readings) { reading in
                    LabeledContent(reading.at.formatted(date: .abbreviated, time: .omitted)) { Text(number.text(reading.value)).monospacedDigit() }
                }
                .onDelete { for i in $0 { Logbook.remove(readings[i], from: goal) } }
            }
        }
        if !steps.isEmpty {
            Section("Done") {
                ForEach(steps) { step in
                    LabeledContent(step.day.formatted(date: .abbreviated, time: .omitted)) {
                        if climb.legs.count > 1 { Text(climb.legs.first { $0.id == step.legID }?.title ?? "") }
                    }
                }
                .onDelete { for i in $0 { Logbook.remove(steps[i], from: goal) } }
            }
        }
    }

    private func press(_ leg: Climb.Leg) { withMotion(AppMotion.snap) { Logbook.check(goal.id, leg) }.map(notices.tell) }

    private func undoLast(_ leg: Climb.Leg) {
        guard let step = (goal.steps ?? []).filter({ $0.legID == leg.id }).max(by: { $0.at < $1.at }) else { return }
        Haptics.undo()
        Logbook.remove(step, from: goal)
    }

    private func rename() {
        let words = title.trimmed
        guard !words.isEmpty, words != goal.title else { return title = goal.title }
        goal.rename(words)
        title = goal.title
        Store.didChange()
    }

    private func setDated(_ isDated: Bool) {
        if isDated { goal.summitOn = goal.summitOn } else { goal.isUndated = true }
        Store.didChange()
    }

    private func read(from health: HealthNumber?) {
        goal.health = health
        Store.didChange()
        guard health != nil else { return }
        Task { await HealthWatch.allow() }
    }
}
