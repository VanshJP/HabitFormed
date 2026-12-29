import SwiftUI

// MARK: - App Canvas

/// The app-wide background menu: Settings → App look, painted behind every
/// screen. A thin persisted list over the shared `CanvasLook` catalogue.
///
/// Raw values are persisted (`AppPreferences.appCanvas`); never change an
/// existing one. The rail follows declaration order. Adding a look is one new
/// case plus one line in `look`.
nonisolated enum AppCanvas: Int, CaseIterable, Identifiable, Sendable {
    // The landscapes, numbered as in Sharp, where they were drawn.
    case summit = 22
    case pines = 26
    case camp = 27
    case lighthouse = 28
    case wave = 29
    case islands = 31
    case classic = 0
    // The plain ones sit up front: the quiet choice should not need a scroll.
    case black = 9
    case graphite = 10
    case navy = 11
    case plum = 12
    case forest = 13
    case midnight = 1
    case mist = 2
    case aurora = 3
    case ember = 4
    case depth = 5
    case tide = 6
    case dusk = 7
    case noir = 8

    /// What the app wears until a look is picked.
    static let standard: AppCanvas = .summit

    static let scenes = allCases.filter { $0.scene != nil }
    static let colors = allCases.filter { $0.scene == nil }

    var id: Int { rawValue }

    /// The landscape this look stands on, if it has one.
    var scene: CanvasScene? {
        switch self {
        case .summit: return .summit
        case .pines: return .pines
        case .camp: return .camp
        case .lighthouse: return .lighthouse
        case .wave: return .wave
        case .islands: return .islands
        default: return nil
        }
    }

    var displayName: String {
        switch self {
        case .summit: return "Summit"
        case .pines: return "Pines"
        case .camp: return "Camp"
        case .lighthouse: return "Lighthouse"
        case .wave: return "Wave"
        case .islands: return "Islands"
        case .classic: return "Classic"
        case .midnight: return "Midnight"
        case .mist: return "Mist"
        case .aurora: return "Aurora"
        case .ember: return "Ember"
        case .depth: return "Depth"
        case .tide: return "Tide"
        case .dusk: return "Dusk"
        case .noir: return "Noir"
        case .black: return "Black"
        case .graphite: return "Graphite"
        case .navy: return "Navy"
        case .plum: return "Plum"
        case .forest: return "Forest"
        }
    }

    /// The art this entry paints, in the light of the hour.
    var look: CanvasLook { look(at: .now) }

    func look(at time: DayPart) -> CanvasLook {
        switch self {
        case .summit, .pines, .camp, .lighthouse, .wave, .islands: return .scene(scene ?? .summit, time)
        case .classic: return .classic
        case .midnight: return .midnight
        case .mist: return .mist
        case .aurora: return .aurora
        case .ember: return .ember
        case .depth: return .depth
        case .tide: return .tide
        case .dusk: return .dusk
        case .noir: return .noir
        case .black: return .black
        case .graphite: return .graphite
        case .navy: return .navy
        case .plum: return .plum
        case .forest: return .forest
        }
    }
}

// MARK: - Look View

/// The one view that paints a canvas, in a single `Canvas` pass. No
/// `TimelineView`: every look is a still.
struct CanvasLookView: View {
    let look: CanvasLook
    var mood: CanvasMood = .ambient
    var tone: AppBackground.Style = .primary

    var body: some View {
        Canvas(opaque: true) { graphics, size in
            look.paint(into: &graphics, size: size, mood: mood, tone: tone)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
