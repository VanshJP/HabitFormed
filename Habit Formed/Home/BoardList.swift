import SwiftUI

/// Home from top to bottom: what it all comes to, then every goal once, with
/// the keys that are for it right under it.
struct BoardList: View {
    var board: Board
    var year: Year
    var home: HomeModel
    var width: CGFloat
    var open: (UUID) -> Void
    var type: (Ask) -> Void

    /// Where the page starts, to come back to.
    static let top = "top"
    /// From one key to the next, and from one goal to the next. Space parts
    /// them, and no line.
    static let gap: CGFloat = 6
    private static let part: CGFloat = 27

    var body: some View {
        let width = min(width - 2 * Metrics.margin, Metrics.bench)
        LazyVStack(spacing: 0) {
            Counter(year: year).id(Self.top)
            ForEach(board.groups) { group in
                GroupView(group: group, home: home, unit: width / 3.5, open: open, type: type)
                    .padding(.top, group.id == board.groups.first?.id ? 18 : Self.part)
            }
            VStack(spacing: 0) {
                ForEach(board.reached) { row in GoalRow(row: row, isReached: true) { open(row.id) } }
            }
            .padding(.top, board.reached.isEmpty ? 0 : Self.part)
            ReminderLine().padding(.top, 14)
            // Room for the line over the foot, so its coming and going moves nothing.
            Color.clear.frame(height: HomeFoot.room)
        }
        .frame(width: width)
        .frame(maxWidth: .infinity)
    }
}

/// One goal: its name, its number, and the keys that are for it.
private struct GroupView: View {
    var group: Board.Group
    var home: HomeModel
    var unit: CGFloat
    var open: (UUID) -> Void
    var type: (Ask) -> Void

    var body: some View {
        VStack(spacing: 0) {
            GoalRow(row: group.row, number: group.number, open: { open(group.id) }, type: type, home: home)
            if group.isWeighed, let scale = group.number {
                InstrumentTouch(ask: scale, home: home, unit: unit) { type(scale) }.frame(height: unit)
            }
            if !group.keys.isEmpty {
                VStack(spacing: BoardList.gap) {
                    ForEach(group.keys) { ask in
                        // How its own stands is beside the name over it.
                        let isOwn = ask.goalID == group.id
                        KeyTouch(ask: ask, home: home, words: isOwn ? ask.did : nil, detail: isOwn ? nil : ask.detail) { open(ask.goalID) }
                    }
                }
                .padding(.top, 14)
            }
        }
    }
}
