import SwiftUI

// MARK: - Day Part

/// The four lights a landscape is drawn in, following the clock.
nonisolated enum DayPart: String, CaseIterable, Hashable, Sendable {
    case dawn, day, dusk, night

    init(hour: Int) {
        switch hour {
        case 5..<9: self = .dawn
        case 9..<17: self = .day
        case 17..<21: self = .dusk
        default: self = .night
        }
    }

    static var now: DayPart { DayPart(hour: Calendar.current.component(.hour, from: .now)) }

    /// When the light next changes.
    static func nextChange(after date: Date = .now, calendar: Calendar = .current) -> Date {
        [5, 9, 17, 21].compactMap { hour in
            calendar.nextDate(after: date, matching: DateComponents(hour: hour), matchingPolicy: .nextTime)
        }.min() ?? date.addingTimeInterval(3600)
    }
}

// MARK: - Canvas Scene

/// The landscapes, drawn by Sharp's art engine and kept as images
/// (`Assets/Scenes`, one per time of day). The land stands at the foot of the
/// home pages; everywhere else the look is its sky alone.
nonisolated enum CanvasScene: String, CaseIterable, Hashable, Sendable {
    case summit, pines, camp, lighthouse, wave, islands

    var summary: String {
        switch self {
        case .summit: return "A mountain with a flag at the top"
        case .pines: return "A cabin among the pines"
        case .camp: return "A tent and a fire by the lake"
        case .lighthouse: return "A lighthouse over the sea"
        case .wave: return "One big wave about to break"
        case .islands: return "Islands floating above the clouds"
        }
    }

    /// Warm where the land is lit by a sun or a fire, cool on the water.
    @MainActor var accent: Color {
        switch self {
        case .summit: return AppColors.tilePalette[6].mix(with: .white, by: 0.30)
        case .pines: return AppColors.tilePalette[8].mix(with: .white, by: 0.25)
        case .camp, .lighthouse: return AppColors.tilePalette[7].mix(with: .white, by: 0.20)
        case .wave: return AppColors.brandBright
        case .islands: return AppColors.tilePalette[5].mix(with: .white, by: 0.25)
        }
    }

    func imageName(at time: DayPart) -> String { "Scenes/\(rawValue)-\(time.rawValue)" }

    /// The sky's colours, sampled from the art: overhead, where the image
    /// begins, and at the horizon.
    func sky(at time: DayPart) -> (high: Color, low: Color, horizon: Color) {
        let hexes = skyHexes(at: time)
        return (Color(hex: hexes.0), Color(hex: hexes.1), Color(hex: hexes.2))
    }

    private func skyHexes(at time: DayPart) -> (String, String, String) {
        switch (self, time) {
        case (.summit, .dawn): return ("1D224A", "352E63", "6B3C6D")
        case (.summit, .day): return ("134380", "115A94", "186A9B")
        case (.summit, .dusk): return ("221742", "431D52", "7F2845")
        case (.summit, .night): return ("050C20", "081630", "152C4B")
        case (.pines, .dawn): return ("113F5B", "23586A", "68683D")
        case (.pines, .day): return ("054D73", "0C6482", "247486")
        case (.pines, .dusk): return ("071E40", "1B2D52", "70425D")
        case (.pines, .night): return ("020F21", "072335", "16454D")
        case (.camp, .dawn): return ("014363", "135771", "3E6768")
        case (.camp, .day): return ("0E443E", "307153", "4B7C55")
        case (.camp, .dusk): return ("1C1440", "421E5C", "8C2C51")
        case (.camp, .night): return ("040B22", "091734", "1B3354")
        case (.lighthouse, .dawn): return ("01455A", "145863", "546657")
        case (.lighthouse, .day): return ("2D4555", "3E575C", "3A4E54")
        case (.lighthouse, .dusk): return ("121C32", "232B48", "63514E")
        case (.lighthouse, .night): return ("050B23", "081835", "3E545B")
        case (.wave, .dawn): return ("2C294B", "4A3456", "645564")
        case (.wave, .day): return ("0F3963", "10446D", "266A7F")
        case (.wave, .dusk): return ("131B35", "2A2644", "644251")
        case (.wave, .night): return ("080F1C", "0A1524", "143241")
        case (.islands, .dawn): return ("142E43", "2A3750", "49455F")
        case (.islands, .day): return ("204A77", "295B82", "235C80")
        case (.islands, .dusk): return ("19183A", "2F244C", "52385D")
        case (.islands, .night): return ("0A1322", "111D2F", "233346")
        }
    }
}

// MARK: - Environment

private struct DayPartKey: EnvironmentKey {
    static let defaultValue: DayPart = .day
}

extension EnvironmentValues {
    /// The light the landscapes are shown in, set by `RootView`.
    var dayPart: DayPart {
        get { self[DayPartKey.self] }
        set { self[DayPartKey.self] = newValue }
    }
}
