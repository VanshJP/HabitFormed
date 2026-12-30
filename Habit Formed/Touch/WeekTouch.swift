import SwiftUI

/// The days of this week, for a step of every day. Any of them so far can be
/// pressed. A key goes down as it is touched, and what it does is done as it is
/// let go, so a finger can still slide off.
struct WeekTouch: View {
    var ask: Ask
    var week: WeekKeys
    var home: HomeModel
    var unit: CGFloat

    @State private var pressing: Int?
    @State private var isHeld = false
    @State private var isGone = false
    @GestureState private var isTouched = false

    var body: some View {
        WeekFace(week, pressing: pressing, unit: unit)
            .motion(travel, value: pressing)
            .motion(travel, value: week)
            .contentShape(Reach(.week(week), unit: unit))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isTouched) { _, touched, _ in touched = true }
                    .onChanged { move in
                        if !isHeld { begin(at: move.startLocation) }
                        if abs(move.translation.height) > unit * 0.7 || abs(move.translation.width) > unit * 0.4 { slideOff() }
                    }
                    .onEnded { move in
                        if !isGone { tap(at: move.startLocation) }
                        isHeld = false
                    }
            )
            .onChange(of: isTouched) { if !isTouched { letGo() } }
            .onChange(of: week) { if !isHeld { pressing = nil } }
    }

    /// Down as fast as a finger, up on its own spring.
    private var travel: Animation { pressing == nil ? Motion.lift : Motion.press }

    private func begin(at point: CGPoint) {
        (isHeld, isGone) = (true, false)
        Haptics.ready()
        pressing = day(at: point).flatMap { $0 <= week.today && !week.isDown[$0] ? $0 : nil }
        if pressing != nil { Haptics.press() }
    }

    private func slideOff() {
        isGone = true
        guard pressing != nil else { return }
        pressing = nil
        Haptics.lift()
    }

    private func tap(at point: CGPoint) {
        guard let i = day(at: point), i <= week.today, let date = Calendar.current.date(byAdding: .day, value: i - week.today, to: .now) else { return Haptics.refuse() }
        if week.isDown[i] { Haptics.lift() }
        week.isDown[i] ? home.takeBack(ask, on: date) : home.take(ask, on: date)
    }

    /// A touch the system took away, to scroll or to leave, never ends, and
    /// what one that did wrote reaches the screen a moment later.
    private func letGo() {
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            if !isTouched { (isHeld, pressing) = (false, nil) }
        }
    }

    private func day(at point: CGPoint) -> Int? {
        let i = Int((Double((point.x - Bench.picture.width * unit / 2) / unit) / WeekFace.pitch).rounded()) + 3
        return (0..<7).contains(i) ? i : nil
    }
}
