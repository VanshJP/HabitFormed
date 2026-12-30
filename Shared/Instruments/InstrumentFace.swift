import SwiftUI

/// Whichever one it is, at a size of so many points to a unit. The panel on a
/// phone is about four units wide.
struct InstrumentFace: View {
    var instrument: Instrument
    var unit: CGFloat

    var body: some View {
        switch instrument {
        case .wheel(let drums): WheelFace(drums: drums, unit: unit)
        case .key(let isDown): KeyFace(press: isDown ? 1 : 0, unit: unit)
        case .week(let week): WeekFace(week, unit: unit)
        case .scale(let tape): ScaleFace(value: tape.value, unit: unit, morning: tape.morning)
        }
    }
}

nonisolated extension Instrument {
    /// How wide its opening is, in units, for what lines up with it.
    var span: Double {
        switch self {
        case .wheel(let drums): drums.span
        case .key: 1.5
        case .week, .scale: 3.5
        }
    }

    /// How tall it is with its rim, and any letters.
    var rise: Double {
        switch self {
        case .wheel: 1.7
        case .key: 1.85
        case .week: 1.78
        case .scale: 1.25
        }
    }
}
