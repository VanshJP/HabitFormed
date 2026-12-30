import SwiftUI

/// One thing to log, on its instrument: a number is slid or typed, and on its
/// goal's own page the drums are pulled and a day of the week picked. What is
/// done is saved at once.
struct InstrumentTouch: View {
    var ask: Ask
    var home: HomeModel
    var unit: CGFloat
    /// Types the number instead.
    var type: () -> Void

    private var dial: Dial { ask.dial }

    var body: some View {
        touch
            .accessibilityElement()
            .accessibilityLabel(ask.title)
            .accessibilityValue(spoken)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { act() }
            .accessibilityAdjustableAction(adjust)
    }

    @ViewBuilder private var touch: some View {
        if case .scale = dial.instrument {
            ScaleTouch(ask: ask, home: home, unit: unit, type: type)
        } else if dial.isMeasured {
            TypedTouch(ask: ask, unit: unit, type: type)
        } else {
            LargeTouch(ask: ask, home: home, unit: unit)
        }
    }

    private var spoken: String {
        let stands = if case .wheel = dial.instrument { "\(dial.text) \(dial.words)" } else { dial.caption }
        return ask.isDone && dial.way != .once ? "\(stands), done" : stands
    }

    private func act() {
        if dial.isMeasured { return type() }
        guard !ask.isClosed else { return Haptics.refuse() }
        ask.isDone ? Haptics.lift() : Haptics.press()
        ask.isDone ? home.takeBack(ask) : home.take(ask)
    }

    private func adjust(_ direction: AccessibilityAdjustmentDirection) {
        let up = direction == .increment
        if dial.isMeasured { return home.give(ask, max(0, dial.value + (up ? 1 : -1) * dial.notch)) }
        // Once is all a key can take.
        let isKey = switch dial.instrument { case .key, .week: true; default: false }
        guard !ask.isClosed, up ? !(isKey && ask.isDone) : ask.isDone else { return Haptics.refuse() }
        up ? home.take(ask) : home.takeBack(ask)
    }
}

/// A number that is only typed: users, dollars.
private struct TypedTouch: View {
    var ask: Ask
    var unit: CGFloat
    var type: () -> Void

    @State private var roller = Roller()

    var body: some View {
        Button(action: type) { TouchFace(ask: ask, unit: unit, roller: roller).contentShape(Reach(ask.dial.instrument, unit: unit)) }.buttonStyle(Pressed { _ in })
    }
}

/// What of an instrument can be touched: what is there and a little round it,
/// and never the margin beside it, where a swipe goes back.
struct Reach: Shape {
    /// In units, across.
    var wide: Double
    var unit: CGFloat

    init(_ instrument: Instrument, unit: CGFloat) {
        wide = switch instrument {
        case .wheel(let drums): drums.pitch * Double(drums.count) + 0.2
        case .key: 1.95
        case .week, .scale: 3.55
        }
        self.unit = unit
    }

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.midX - wide * unit / 2, y: rect.minY, width: wide * unit, height: rect.height))
    }
}

/// Says when a finger is on it. The instrument shows the press itself.
struct Pressed: ButtonStyle {
    var change: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onChange(of: configuration.isPressed) { change($1) }
    }
}

/// An instrument as it moves: drums that roll, keys under a finger.
struct TouchFace: View {
    var ask: Ask
    var unit: CGFloat
    /// The key a finger is on: which day of a week, or 0.
    var pressing: Int?
    var grip = WheelFace.Grip.none
    var roller: Roller

    private struct Shown: Equatable {
        var id: Ask.ID
        var dial: Dial
    }

    var body: some View {
        face
            .onAppear { roller.set(Drums(ask.dial)) }
            .onChange(of: Shown(id: ask.id, dial: ask.dial)) { old, new in
                guard case .wheel(let drums) = new.dial.instrument else { return }
                // From another instrument it comes up already turned.
                guard case .wheel = old.dial.instrument else { return roller.set(drums) }
                roller.roll(to: drums)
            }
    }

    @ViewBuilder private var face: some View {
        switch ask.dial.instrument {
        case .wheel(let drums): RollingWheel(roller: roller, start: drums, unit: unit, grip: ask.isClosed ? .none : grip)
        case .key(let isDown):
            KeyFace(press: isDown || pressing != nil ? 1 : 0, unit: unit).motion(travel, value: isDown || pressing != nil)
        case .week(let week):
            WeekFace(week, pressing: pressing, unit: unit).motion(travel, value: pressing).motion(travel, value: week)
        case .scale(let tape): ScaleFace(value: tape.value, unit: unit, morning: tape.morning)
        }
    }

    /// Down as fast as a finger, up on its own spring.
    private var travel: Animation { pressing == nil ? Motion.lift : Motion.press }
}

/// Only this is drawn again as the drums turn.
struct RollingWheel: View {
    var roller: Roller
    /// What it shows from its very first picture.
    var start: Drums
    var unit: CGFloat
    var grip: WheelFace.Grip

    var body: some View {
        let drums = roller.isSet ? roller.drums : start
        ZStack {
            WheelFace(drums: drums, unit: unit, grip: grip).id(drums.count).transition(.opacity)
        }
        .motion(Motion.quick, value: drums.count)
    }
}
