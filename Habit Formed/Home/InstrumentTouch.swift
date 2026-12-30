import SwiftUI

/// The instrument of one step, and everything a finger can do to it. A tap
/// checks off and a second takes back; a pull always counts one more; a number
/// that is measured waits to be set. A key goes down as it is touched, and what
/// it does is done as it is let go, so a finger can still slide off.
struct InstrumentTouch: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat
    /// Types the number instead.
    var type: () -> Void

    @State private var roller = Roller()
    @State private var grab: Grab?
    @State private var pressing: Int?
    @State private var tape: Double?
    @GestureState private var isTouched = false

    private struct Grab {
        var dial: Dial
        var drums: Drums
        /// The drum it is on.
        var index: Int
        var isMoved = false
    }

    private struct Shown: Equatable {
        var id: Ask.ID
        var dial: Dial
    }

    private var dial: Dial { home.draft(for: ask).map(ask.dial.at) ?? ask.dial }
    /// A guessed step waits as an untouched one.
    private var isOpen: Bool { !ask.isClosed && home.guess == nil }

    var body: some View {
        face
            .contentShape(.rect)
            .gesture(gesture)
            .onChange(of: isTouched) { if !isTouched { letGo() } }
            .onAppear { roller.set(Drums(dial)) }
            .onChange(of: Shown(id: ask.id, dial: dial)) { old, new in
                if grab == nil { pressing = nil }
                guard grab == nil, case .wheel(let drums) = new.dial.instrument else { return }
                // From another instrument it comes up already turned.
                guard case .wheel = old.dial.instrument else {
                    var still = Transaction()
                    still.disablesAnimations = true
                    return withTransaction(still) { roller.set(drums) }
                }
                old.id == new.id ? roller.roll(to: drums) : roller.go(to: drums)
            }
            .accessibilityElement()
            .accessibilityLabel(ask.title)
            .accessibilityValue(spoken)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tap(at: nil) }
            .accessibilityAdjustableAction(adjust)
    }

    private var spoken: String {
        let stands = if case .wheel = dial.instrument { "\(dial.text) \(dial.words)" } else { dial.caption }
        return ask.isDone && dial.way != .once ? "\(stands), done" : stands
    }

    @ViewBuilder private var face: some View {
        switch dial.instrument {
        case .wheel:
            RollingWheel(roller: roller, unit: unit, grip: ask.isClosed ? .none : dial.isMeasured ? .each : .one)
        case .key(let isDown):
            KeyFace(press: isDown || pressing != nil ? 1 : 0, unit: unit).motion(travel, value: isDown || pressing != nil)
        case .week(let week):
            WeekFace(week, pressing: pressing, unit: unit).motion(travel, value: pressing).motion(travel, value: week)
        case .scale(let stood):
            ScaleFace(value: tape ?? stood.value, unit: unit, morning: stood.morning)
                .motion(tape == nil ? Motion.roll : nil, value: tape ?? stood.value)
        }
    }

    /// Down as fast as a finger, up on its own spring.
    private var travel: Animation { pressing == nil ? Motion.lift : Motion.press }

    private var gesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($isTouched) { _, touched, _ in touched = true }
            .onChanged { move in
                if grab == nil { begin(at: move.startLocation) }
                drag(move.translation)
            }
            .onEnded { move in
                end(move)
                (grab, tape) = (nil, nil)
                rest()
            }
    }

    // MARK: - A finger

    /// A touch the system took away, to scroll or to leave, never ends. After
    /// one that did there is nothing left to put back.
    private func letGo() {
        Task {
            guard !isTouched, grab != nil else { return }
            (grab, pressing, tape) = (nil, nil, nil)
            roller.roll(to: Drums(dial))
        }
    }

    /// What was written reaches the screen a moment later, and a key is held
    /// down until it does, or it would start to rise first.
    private func rest() {
        guard pressing != nil else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            if grab == nil { pressing = nil }
        }
    }

    private func begin(at point: CGPoint) {
        home.calm()
        Haptics.ready()
        let drums = Drums(dial)
        var index = drums.accent
        if dial.isMeasured, case .wheel = dial.instrument {
            // Whichever drum it came down on.
            let across = Double((point.x - faceWidth / 2) / unit)
            index = min(max(Int((across / drums.pitch + Double(drums.count - 1) / 2).rounded()), 0), drums.count - 1)
        }
        grab = Grab(dial: dial, drums: drums, index: index)
        guard isOpen else { return }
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
        guard isOpen, var held = grab else { return }
        if hypot(by.width, by.height) > 5 { held.isMoved = true }
        grab = held
        guard held.isMoved else { return }
        switch dial.instrument {
        case .wheel:
            var notches = Double(by.height / unit) / WheelFace.face
            // One pull is one: past that it only gives a little.
            if !dial.isMeasured, abs(notches) > 1 { notches = (notches < 0 ? -1 : 1) * (1 + (abs(notches) - 1) * 0.12) }
            roller.hold(Drums(held.dial, least: held.drums.count, touched: held.index, by: -Self.detent(notches)))
        case .scale:
            let value = max(0, held.dial.value - Double(by.width / unit) / ScaleFace.whole)
            let (was, now) = (tape ?? held.dial.value, value)
            if was.rounded(.down) != now.rounded(.down) { Haptics.tick() } else if Int(was * 10) != Int(now * 10) { Haptics.graze() }
            tape = value
        case .key: if hypot(by.width, by.height) > unit { slideOff() }
        case .week: if abs(by.height) > unit * 0.7 || abs(by.width) > unit * 0.4 { slideOff() }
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
        guard let held = grab else { return }
        guard isOpen else {
            if home.guess == nil { Haptics.refuse() }
            return
        }
        guard held.isMoved else { return tap(at: move.startLocation) }
        // A drum to be set spins on by itself; one to be counted is only pulled.
        let on = move.predictedEndTranslation.height - move.translation.height
        let flung = Double((move.translation.height + on * (dial.isMeasured ? 0.7 : 0.3)) / unit) / WheelFace.face
        switch dial.instrument {
        case .wheel where dial.isMeasured:
            give(held.dial.value - flung.rounded() * held.drums.worth(of: held.index, on: held.dial))
        case .wheel:
            if flung > 0.25 { count() } else if flung < -0.25 { takeBack() } else { roller.roll(to: Drums(dial)) }
        case .scale:
            let slid = move.translation.width + (move.predictedEndTranslation.width - move.translation.width) * 0.2
            give(held.dial.value - Double(slid / unit) / ScaleFace.whole)
        case .key, .week:
            if pressing != nil || hypot(move.translation.width, move.translation.height) < unit * 0.3 { tap(at: move.startLocation) }
        }
    }

    private func tap(at point: CGPoint?) {
        guard isOpen else { return Haptics.refuse() }
        if dial.isMeasured { return type() }
        if case .week(let week) = dial.instrument, let i = point.map(day) ?? week.today {
            guard i <= week.today, let date = Calendar.current.date(byAdding: .day, value: i - week.today, to: .now) else { return Haptics.refuse() }
            if week.isDown[i] { Haptics.lift() } else if point == nil { Haptics.press() }
            return week.isDown[i] ? home.takeBack(ask, on: date) : home.take(ask, on: date)
        }
        if case .key = dial.instrument, ask.isDone || point == nil { ask.isDone ? Haptics.lift() : Haptics.press() }
        ask.isDone ? takeBack() : home.take(ask)
    }

    private func adjust(_ direction: AccessibilityAdjustmentDirection) {
        guard isOpen else { return }
        let up = direction == .increment
        if dial.isMeasured { return give(dial.value + (up ? 1 : -1) * dial.notch) }
        // A key that is down cannot go further.
        let isKey = switch dial.instrument { case .key, .week: true; default: false }
        if up ? isKey && ask.isDone : !ask.isDone { return Haptics.refuse() }
        up ? home.take(ask) : home.takeBack(ask)
    }

    // MARK: - What comes of it

    private func count() {
        home.take(ask)
        // Refused, or worth more than a notch: the drums go where they belong.
        roller.roll(to: Drums(ask.dial))
    }

    private func takeBack() {
        if ask.isDone { home.takeBack(ask) } else { Haptics.refuse() }
        roller.roll(to: Drums(ask.dial))
    }

    private func give(_ value: Double) {
        let value = max(0, (value / dial.unit).rounded() * dial.unit)
        home.turn(ask, to: abs(value - ask.dial.value) < dial.unit / 2 ? nil : value)
        roller.roll(to: Drums(dial))
    }

    private func day(at point: CGPoint) -> Int? {
        let i = Int((Double((point.x - faceWidth / 2) / unit) / WeekFace.pitch).rounded()) + 3
        return (0..<7).contains(i) ? i : nil
    }

    private var faceWidth: CGFloat {
        switch dial.instrument {
        case .key: 2.2 * unit
        case .wheel, .week, .scale: Bench.picture.width * unit
        }
    }
}

/// Only this is drawn again as the drums turn.
private struct RollingWheel: View {
    var roller: Roller
    var unit: CGFloat
    var grip: WheelFace.Grip

    var body: some View {
        ZStack {
            WheelFace(drums: roller.drums, unit: unit, grip: grip).id(roller.drums.count).transition(.opacity)
        }
        .motion(Motion.quick, value: roller.drums.count)
    }
}
