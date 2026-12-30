#if DEBUG
import SwiftUI

/// `-demo many -open share -cards 1` writes every kind of card to Documents,
/// to look at what friends get.
enum CardExport {
    static func runIfAsked(_ climbs: [Climb]) {
        guard Demo.isOn, UserDefaults.standard.bool(forKey: "cards"), !climbs.isEmpty else { return }
        let now = Date.now
        var cards: [(String, Card)] = [1, 4, 12, 28].filter { $0 <= climbs.count }.map {
            ("year\($0)", Card(climbs: Array(climbs.prefix($0)), now: now))
        }
        var quiet = Array(climbs.prefix(4))
        for i in quiet.indices { quiet[i].steps = [] }
        cards.append(("quiet", Card(climbs: quiet, now: now)))
        for i in climbs.indices.prefix(14) { cards.append(("goal\(i)", Card(climbs: climbs, goalID: climbs[i].id, now: now))) }

        var reached = climbs
        reached[0].summitedAt = now
        cards.append(("reached", Card(climbs: reached, goalID: reached[0].id, now: now)))
        var long = climbs
        long[climbs.count - 1].title = "Get my little recipe app to ten thousand weekly users before the summer"
        cards.append(("long", Card(climbs: long, goalID: long[climbs.count - 1].id, now: now)))

        // Today's steps taken, to see it orange.
        var warm = Array(climbs.prefix(4))
        for ask in warm.asks(on: now) {
            guard case .step(let leg) = ask.kind, let i = warm.firstIndex(where: { $0.id == ask.goalID }) else { continue }
            warm[i].steps.append(.init(legID: leg.id, day: Calendar.current.startOfDay(for: now), at: now))
        }
        cards.append(("warm", Card(climbs: warm, now: now)))

        let folder = URL.documentsDirectory.appending(path: "cards")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // The app's icon: the wheel, one step in.
        for (scheme, look) in [(ColorScheme.light, "Day"), (.dark, "Night")] {
            let wheel = WheelFace(drums: Drums(1).since(Drums(2)), unit: 440).frame(width: 1_024, height: 1_024).environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: wheel)
            renderer.scale = 1
            try? renderer.uiImage?.pngData()?.write(to: folder.appending(path: "Wheel\(look).png"))
        }
        for (name, card) in cards {
            for (scheme, look) in [(ColorScheme.light, "day"), (.dark, "night")] {
                try? CardPicture.draw(card, scheme: scheme)?.pngData()?.write(to: folder.appending(path: "\(name)-\(look).png"))
            }
        }
    }
}
#endif
