import SwiftUI

/// What you do for a goal: the keys of every goal that is for it, and one more
/// to make.
struct PartKeys: View {
    var parts: [Climb]
    var now: Date
    var home: HomeModel
    var open: (UUID) -> Void
    var add: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: BoardList.gap) {
            ForEach(parts.board(on: now).groups.flatMap(\.keys)) { ask in
                KeyTouch(ask: ask, home: home, detail: ask.detail) { open(ask.goalID) }
            }
            Button(action: add) { PlanRow(mark: .new, title: "Add something you do for it") }
                .buttonStyle(.plain)
                .padding(.top, parts.isEmpty ? 0 : 4)
        }
        .frame(maxWidth: Metrics.bench)
        .frame(maxWidth: .infinity)
    }
}
