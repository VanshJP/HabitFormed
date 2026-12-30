import Foundation

/// What the guide makes of a few typed words: a goal, not yet begun.
nonisolated struct Plan: Equatable, Sendable {
    var title: String
    var name: String
    var summitOn: Date
    /// The day, and how often, were given and not only supposed.
    var saysDay = false
    var saysPace = false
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
        guard let number else { return }
        run(from: value, to: number.target)
    }

    /// Ends it somewhere else, the same way.
    mutating func aim(at value: Double) {
        guard let number else { return }
        run(from: number.start, to: value)
    }

    private mutating func run(from start: Double, to target: Double) {
        guard let number, number.target != number.start, start != target else { return }
        let stretch = (target - start) / (number.target - number.start)
        // Close together, whole numbers would put a camp where it starts.
        let round = abs(target - start) < 8 && ["lb", "kg", "%"].contains(number.unit) ? 0.1 : 1
        func moved(_ gate: Double) -> Double { gate == number.target ? target : ((start + (gate - number.start) * stretch) / round).rounded() * round }
        self.number = .init(unit: number.unit, start: start, target: target)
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
        outline.number = self.number
        for i in outline.legs.indices { outline.legs[i].gate = outline.legs[i].gate.map(moved) }
        self.outline = outline
    }
}
