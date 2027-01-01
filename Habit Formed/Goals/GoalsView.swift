import SwiftData
import SwiftUI

/// How the year's goals are doing, on one page: what moves bit by bit, what is done
/// once, and what Apple Health keeps by itself.
struct GoalsView: View {
    @Environment(Notices.self) private var notices
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.backdrop) private var backdrop
    @Query(sort: \Goal.place) private var goals: [Goal]

    @State private var open: Goal?
    @State private var asking: Climb?
    @State private var isAdding = false
    @State private var pendingDelete: Goal?

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: AppLayout.gap, alignment: .top), count: typeSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        let faces = goals.map { GoalFace($0.climb) }
        VStack(alignment: .leading, spacing: 20) {
            heading(faces)
            if faces.isEmpty {
                ContentUnavailableView {
                    Label("No goals yet", systemImage: "target").onPaper()
                } description: {
                    Text("Anything you want from the year: a number, or one thing to do.").onPaper()
                } actions: {
                    Button("Add goals") { isAdding = true }.buttonStyle(.borderedProminent)
                }
            }
            shelf("In progress", faces.filter { $0.shelf == .progress })
            shelf("One time", faces.filter { $0.shelf == .once })
            let readings = faces.filter { $0.shelf == .health }
            if !readings.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("From Apple Health").font(.headline).onPaper().accessibilityAddTraits(.isHeader)
                    HealthReadingsCard(faces: readings) { id in open = goal(id) }
                }
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 24)
        .navigationDestination(item: $open) { GoalPage(goal: $0).modelContainer(Store.container) }
        .sheet(isPresented: $isAdding) { AddGoalsView() }
        .asksNumber($asking, save: record)
        .alert("Delete this goal?", isPresented: Binding { pendingDelete != nil } set: { if !$0 { pendingDelete = nil } }, presenting: pendingDelete) { goal in
            Button("Delete", role: .destructive) { goal.delete() }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This deletes \($0.title) and its history.") }
        .onAppear(perform: openDemo)
    }

    private func heading(_ faces: [GoalFace]) -> some View {
        let counted = faces.filter { $0.shelf != .health }
        return HStack(spacing: 12) {
            Text("Goals").font(.largeTitle.bold()).onPaper().accessibilityAddTraits(.isHeader)
            Spacer()
            if !counted.isEmpty {
                Text("\(counted.count { $0.isDone }) of \(counted.count) done").font(.subheadline).foregroundStyle(backdrop == .plain ? .secondary : .primary).monospacedDigit().onPaper()
            }
            // Up here and not in the bar, where it would sit on the tiles going by.
            Button { isAdding = true } label: { Image(systemName: "plus").font(.title3.weight(.medium)).frame(width: 30, height: 30) }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .accessibilityLabel("Add goals")
        }
    }

    @ViewBuilder private func shelf(_ name: String, _ faces: [GoalFace]) -> some View {
        if !faces.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(name).font(.headline).onPaper().accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: columns, spacing: AppLayout.gap) {
                    ForEach(faces) { face in
                        GoalTile(face: face, open: { open = goal(face.id) }, act: { act(face) })
                            .contextMenu {
                                Button("Open", systemImage: "info.circle") { open = goal(face.id) }
                                Button("Delete", systemImage: "trash", role: .destructive) { pendingDelete = goal(face.id) }
                            }
                    }
                }
            }
        }
    }

    private func goal(_ id: UUID) -> Goal? { goals.first { $0.id == id } }

    private func act(_ face: GoalFace) {
        switch face.act {
        case .add(let leg): press(face.id, leg)
        case .today(let leg, let isDone): if isDone { release(face.id, leg) } else { press(face.id, leg) }
        case .once(let leg): if face.isDone { release(face.id, leg) } else { press(face.id, leg) }
        case .number: asking = goal(face.id)?.climb
        case .none: open = goal(face.id)
        }
    }

    private func press(_ id: UUID, _ leg: Climb.Leg) {
        withMotion(AppMotion.snap) { Logbook.check(id, leg) }.map(notices.tell)
    }

    private func release(_ id: UUID, _ leg: Climb.Leg) {
        Haptics.undo()
        notices.clear()
        withMotion(AppMotion.snap) { Logbook.uncheck(id, leg: leg.id) }
    }

    private func record(_ climb: Climb, _ value: Double) {
        withMotion(AppMotion.settle) { Logbook.record(climb.id, value) }.map(notices.tell)
    }

    private func openDemo() {
        switch Demo.opens {
        case "goal": open = goals[safe: Demo.goalIndex]
        case "number": asking = goals[safe: Demo.goalIndex]?.climb
        case "add": isAdding = true
        default: break
        }
    }
}
