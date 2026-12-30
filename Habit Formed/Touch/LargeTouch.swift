import SwiftUI

/// On its goal's own page. The drums can be pulled: down counts one more, as
/// many times as it was done, and up takes one back. Any day of the week so
/// far can be pressed. A key goes down as it is touched, and what it does is
/// done as it is let go, so a finger can still slide off.
struct LargeTouch: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat

    @State private var roller = Roller()
    @State private var pressing: Int?
    @State private var isHeld = false
    @State private var isMoved = false
    @GestureState private var isTouched = false

    private var dial: Dial { ask.dial }

    var body: some View {
        TouchFace(ask: ask, unit: unit, pressing: pressing, grip: .one, roller: roller)
            .contentShape(Reach(dial.instrument, unit: unit))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isTouched) { _, touched, _ in touched = true }
                    .onChanged { move in
                        if !isHeld { begin(at: move.startLocation) }
                        drag(move.translation)
                    }
                    .onEnded { move in
                        end(move)
                        isHeld = false
                    }
            )
            .onChange(of: isTouched) { if !isTouched { letGo() } }
            .onChange(of: dial) { if !isHeld { pressing = nil } }
    }

    private func begin(at point: CGPoint) {
        (isHeld, isMoved) = (true, false)
        Haptics.ready()
        guard !ask.isClosed else { return }
        switch dial.instrument {
        case .key(let isDown):
            pressing = 0
            if !isDown { Haptics.press() }
        case .week(let week):
            pressing = day(at: point).flatMap { $0 <= week.today && !week.isDown[$0] ? $0 : nil }
            if pressing != nil { Haptics.press() }
        default: break
        }
    }

    private func drag(_ by: CGSize) {
        if hypot(by.width, by.height) > 5 { isMoved = true }
        guard !ask.isClosed, isMoved else { return }
        switch dial.instrument {
        case .wheel:
            var notches = Double(by.height / unit) / WheelFace.face
            // One pull is one: past that it only gives a little.
            if abs(notches) > 1 { notches = (notches < 0 ? -1 : 1) * (1 + (abs(notches) - 1) * 0.12) }
            let drums = Drums(dial)
            roller.hold(Drums(dial, least: drums.count, touched: drums.accent, by: -Self.detent(notches)))
        case .key: if hypot(by.width, by.height) > unit { slideOff() }
        case .week: if abs(by.height) > unit * 0.7 || abs(by.width) > unit * 0.4 { slideOff() }
        case .scale: break
        }
    }

    /// A drum rests in each digit: it is slow to leave one and falls into the
    /// next.
    private static func detent(_ notches: Double) -> Double { notches - 0.7 * sin(2 * .pi * notches) / (2 * .pi) }

    private func slideOff() {
        guard pressing != nil else { return }
        pressing = nil
        if !ask.isDone { Haptics.lift() }
    }

    private func end(_ move: DragGesture.Value) {
        guard !ask.isClosed else { return Haptics.refuse() }
        if !isMoved || pressing != nil { return tap(at: move.startLocation) }
        guard case .wheel = dial.instrument else { return }
        let on = move.predictedEndTranslation.height - move.translation.height
        let pulled = Double((move.translation.height + on * 0.3) / unit) / WheelFace.face
        if pulled > 0.25 { home.take(ask) } else if pulled < -0.25 { takeBack() }
        // Refused, or worth more than a notch: the drums go where they belong.
        roller.roll(to: Drums(dial))
    }

    private func tap(at point: CGPoint) {
        switch dial.instrument {
        case .week(let week):
            guard let i = day(at: point), i <= week.today, let date = Calendar.current.date(byAdding: .day, value: i - week.today, to: .now) else { return Haptics.refuse() }
            if week.isDown[i] { Haptics.lift() }
            week.isDown[i] ? home.takeBack(ask, on: date) : home.take(ask, on: date)
        case .key:
            if ask.isDone { Haptics.lift() }
            ask.isDone ? home.takeBack(ask) : home.take(ask)
        default: ask.isDone ? takeBack() : home.take(ask)
        }
    }

    private func takeBack() { ask.isDone ? home.takeBack(ask) : Haptics.refuse() }

    /// A touch the system took away, to scroll or to leave, never ends, and
    /// what one that did wrote reaches the screen a moment later.
    private func letGo() {
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            guard !isTouched else { return }
            (isHeld, pressing) = (false, nil)
            if case .wheel = dial.instrument { roller.roll(to: Drums(dial)) }
        }
    }

    private func day(at point: CGPoint) -> Int? {
        let i = Int((Double((point.x - Bench.picture.width * unit / 2) / unit) / WeekFace.pitch).rounded()) + 3
        return (0..<7).contains(i) ? i : nil
    }
}
