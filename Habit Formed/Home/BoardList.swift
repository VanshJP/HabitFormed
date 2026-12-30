import SwiftUI

/// Home from top to bottom: what it all comes to, the scale, today's keys by
/// the thumb, and under them what can wait and every goal.
struct BoardList: View {
    var board: Board
    var year: Year
    var home: HomeModel
    /// What can be seen at once, without scrolling.
    var screen: CGSize
    var open: (UUID) -> Void
    var type: (Ask) -> Void

    /// Where the page starts, to come back to.
    static let top = "top"

    var body: some View {
        let width = min(screen.width - 2 * Metrics.margin, Metrics.bench)
        let room = Room(height: screen.height, width: width, keys: board.today.count, hasScale: !board.scales.isEmpty)
        LazyVStack(spacing: 0) {
            VStack(spacing: Room.part) {
                Counter(year: year, unit: room.counter, hasDots: room.hasDots)
                if let first = board.scales.first { Weighing(ask: first, home: home, unit: room.unit, type: type) }
                if !board.today.isEmpty {
                    VStack(spacing: Room.gap) { ForEach(board.today) { key($0) } }
                }
            }
            .id(Self.top)
            VStack(spacing: Room.part) {
                // Rarely two: weight and body fat.
                ForEach(board.scales.dropFirst()) { Weighing(ask: $0, home: home, unit: room.unit, type: type).id($0.id) }
            }
            .padding(.top, board.scales.count > 1 ? Room.part : 0)
            LazyVStack(spacing: Room.gap) { ForEach(board.waiting) { key($0, isResting: true).id($0.id) } }
                .padding(.top, board.waiting.isEmpty ? 0 : 20)
            VStack(spacing: 0) {
                ForEach(board.rows) { row in GoalRow(row: row) { open(row.id) } }
                ForEach(board.reached) { row in GoalRow(row: row, isReached: true) { open(row.id) } }
            }
            .padding(.top, 20)
            ReminderLine().padding(.top, 10)
        }
        .frame(width: width)
        .frame(maxWidth: .infinity)
    }

    private func key(_ ask: Ask, isResting: Bool = false) -> some View {
        KeyTouch(ask: ask, home: home, isResting: isResting) { type(ask) }
    }
}

/// The scale and what it reads.
private struct Weighing: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat
    var type: (Ask) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            InstrumentTouch(ask: ask, home: home, unit: unit) { type(ask) }.frame(height: unit)
            Text(ask.dial.short)
                .font(.face(.small)).monospacedDigit().foregroundStyle(palette.quiet)
                .contentTransition(.numericText())
                .motion(Motion.quick, value: ask.dial.short)
                .padding(.top, 5)
                .accessibilityHidden(true)
        }
    }
}
