import SwiftUI

/// A goal while it is being typed. What it comes to is read as the words go in.
@Observable
final class GoalDraft {
    var text = ""
    /// The same from word to word, so that it is one goal changing.
    private let id = UUID()
    /// The words without the goal they name: "Lift twice a week".
    private var said = ""
    private(set) var plan: Plan?
    /// What was picked over the words, until they say otherwise.
    private(set) var perWeek: Int?
    private(set) var day: Date?
    /// The number as they put it: the 170 of "weigh 170 lb", the 20 of "lose 20
    /// pounds". None when it was only supposed.
    private(set) var aim: Double?
    /// The goal it is for.
    var partOf: UUID? { didSet { hasPicked = true } }
    private var hasPicked = false
    /// Where its number stands is being given.
    private(set) var asksNumber = false

    var step: Climb.Leg? { plan?.legs.first }
    /// Done so often, or once: not a count, whose pace follows from its day.
    var hasPace: Bool { step.map { $0.adds == 0 } ?? false }

    /// As it will stand at Home: its name, and the key for it.
    var group: Board.Group? {
        guard let plan else { return nil }
        let climb = Climb(id: id, title: plan.title, name: plan.name, startsOn: Calendar.current.startOfDay(for: .now), summitOn: plan.summitOn,
                          isUndated: !plan.saysDay, partOf: partOf, number: plan.number, legs: plan.legs)
        return [climb].board(on: .now).groups.first
    }

    /// Reads the words as they are typed.
    func look(among wholes: [Climb] = []) {
        let named = Self.whole(in: text, among: wholes)
        if !hasPicked, let named { (partOf, hasPicked) = (named.id, false) }
        said = named?.rest ?? text.trimmed
        let read = said.count > 2 ? Guide.goal(said) : nil
        // Picked for other words: a number has no pace, and what goes on no day.
        if read?.saysPace != false || read?.legs.first?.adds != 0 { perWeek = nil }
        if read?.saysDay != false || read?.legs.first?.goesOn == true { day = nil }
        plan = read == nil ? nil : Guide.goal(said, perWeek: perWeek, by: day)
        aim = number()
    }

    private func number() -> Double? {
        guard let plan, let number = plan.number else { return nil }
        guard plan.asksStart, let other = Guide.goal(said, startingAt: number.start * 1.1, by: day)?.number else { return number.target }
        // Wherever it starts it goes to the same place, or as far.
        if other.target == number.target { return number.target }
        let far = abs(number.target - number.start)
        return abs(abs(other.target - other.start) - far) < 0.01 ? far : nil
    }

    func pick(perWeek: Int) {
        self.perWeek = perWeek
        plan = Guide.goal(said, perWeek: perWeek, by: day)
    }

    func pick(day: Date) {
        self.day = Calendar.current.startOfDay(for: day)
        plan = Guide.goal(said, perWeek: perWeek, by: self.day)
    }

    /// Only the person knows where the number is now.
    func askNumber() { asksNumber = true }
    func back() { asksNumber = false }

    /// The goal with its number where they said. A loss is counted from there,
    /// and a count from nothing has come this far already.
    func plan(at value: Double) -> (plan: Plan, reading: Double?)? {
        guard let plan, let again = Guide.goal(said, startingAt: value, by: day) else { return nil }
        return plan.asksStart ? (again, nil) : (plan, value == plan.number?.start ? nil : value)
    }

    /// "Lift twice a week for my weight": the goal it names, if there is one,
    /// and the rest of it.
    static func whole(in text: String, among wholes: [Climb]) -> (id: UUID, rest: String)? {
        guard let last = text.lowercased().range(of: " for ", options: .backwards) else { return nil }
        let said = Set(Words.of(String(text[last.upperBound...])).filter { $0.value == nil }.map(\.stem)).subtracting(Lexicon.stops)
        guard !said.isEmpty else { return nil }
        let found = wholes.filter { said.isSubset(of: Set(Words.of("\($0.title) \($0.numberName)").map(\.stem))) }
        return found.count == 1 ? (found[0].id, String(text[..<last.lowerBound]).trimmed) : nil
    }
}
