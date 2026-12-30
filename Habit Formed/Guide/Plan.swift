import Foundation

/// What the guide makes of a few typed words: a whole goal, not yet begun.
nonisolated struct Plan: Equatable, Sendable {
    var title: String
    var name: String
    var summitOn: Date
    var number: Climb.Number?
    /// The number cannot be guessed ("170 lb" from where?), so it is asked.
    var asksStart = false
    var legs: [Climb.Leg]
    /// What the legs were sized from, to size them again for another day.
    var outline: Guide.Outline?
}

nonisolated extension Plan {
    /// Starts the number somewhere else, its camps keeping their share of the
    /// way.
    mutating func start(from value: Double) {
        guard let number, number.target != number.start, value != number.target else { return }
        let stretch = (number.target - value) / (number.target - number.start)
        func moved(_ gate: Double) -> Double { gate == number.target ? gate : (value + (gate - number.start) * stretch).rounded() }
        self.number?.start = value
        for i in legs.indices {
            legs[i].gate = legs[i].gate.map(moved)
            guard legs[i].adds != 0 else { continue }
            let times = max(1, Int((Double(legs[i].times) * abs(stretch)).rounded(.up)))
            if legs[i].everyDays > 0 {
                let every = legs[i].everyDays * legs[i].times / times
                legs[i].everyDays = every > 7 ? every : 0
            }
            legs[i].times = times
        }
        guard var outline else { return }
        outline.number?.start = value
        for i in outline.legs.indices { outline.legs[i].gate = outline.legs[i].gate.map(moved) }
        self.outline = outline
    }
}
