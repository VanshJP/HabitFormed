import SwiftUI

/// One thing to log, on its instrument: a weight is slid, a number turned digit
/// by digit, a count turned up and down, a day of the week pressed. What is done
/// is saved at once.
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
        switch dial.instrument {
        case .scale: ScaleTouch(ask: ask, home: home, unit: unit, type: type)
        case .wheel where dial.isMeasured: FlipDrums(dial: dial, least: ask.drums, unit: unit, set: { home.give(ask, $0) }, tap: type)
        case .wheel: WheelTouch(ask: ask, home: home, unit: unit)
        case .week(let week): WeekTouch(ask: ask, week: week, home: home, unit: unit)
        case .key: KeyTouch(ask: ask, home: home, detail: ask.detail)
        }
    }

    private var spoken: String {
        let stands = if case .wheel = dial.instrument { "\(dial.text) \(dial.words)" } else { dial.caption }
        return ask.isDone && dial.way != .once ? "\(stands), done" : stands
    }

    /// Turned, and not pressed: a count.
    private var isTurned: Bool { if case .wheel = dial.instrument { true } else { false } }

    private func act() {
        if dial.isMeasured { return type() }
        guard !ask.isClosed else { return Haptics.refuse() }
        if isTurned { return count(1) }
        ask.isDone ? Haptics.lift() : Haptics.press()
        ask.isDone ? home.takeBack(ask) : home.take(ask)
    }

    private func adjust(_ direction: AccessibilityAdjustmentDirection) {
        let up = direction == .increment
        if dial.isMeasured { return home.give(ask, max(0, dial.value + (up ? 1 : -1) * dial.notch)) }
        if isTurned { return count(up ? 1 : -1) }
        // Once is all a key can take.
        guard !ask.isClosed, up != ask.isDone else { return Haptics.refuse() }
        up ? home.take(ask) : home.takeBack(ask)
    }

    private func count(_ steps: Int) { if !home.turn(ask, by: steps) { Haptics.refuse() } }
}

/// What of an instrument can be touched: what is there and a little round it,
/// and never the margin beside it, where a swipe goes back, nor the words over it.
struct Reach: Shape {
    /// In units, across.
    var wide: Double
    /// And up and down, when its picture is taller than it is.
    var tall: Double?
    var unit: CGFloat

    init(_ instrument: Instrument, unit: CGFloat) {
        wide = switch instrument {
        case .wheel(let drums): drums.pitch * Double(drums.count) + 0.2
        case .key: 1.95
        case .week, .scale: 3.55
        }
        tall = switch instrument {
        case .scale: 1
        // A drum is 1.5 tall. A swipe on the words over it is the page's.
        case .wheel: 1.6
        case .key, .week: nil
        }
        self.unit = unit
    }

    func path(in rect: CGRect) -> Path {
        let height = tall.map { $0 * unit } ?? rect.height
        return Path(CGRect(x: rect.midX - wide * unit / 2, y: rect.midY - height / 2, width: wide * unit, height: height))
    }
}

/// Says when a finger is on it. The instrument shows the press itself.
struct Pressed: ButtonStyle {
    var change: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onChange(of: configuration.isPressed) { change($1) }
    }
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
