import Foundation

nonisolated extension Guide {
    private static let pounds = #"(lbs?|pounds|kgs?|kilos)"#
    /// "Lose 20 pounds" is said of a body, and "cut 200 pounds of trash" is not.
    /// So is "get to 170", when that is all there is to it.
    private static let ownWeight = [
        Pattern(#"\b(weigh|weight|slim|bulk|bulking)\b"#),
        Pattern(#"\b(lose|drop|shed|cut|gain)\b( \w+){0,2}? \d[\d.]* ?(\#(pounds)(?! of (?!muscle|fat|body|mass))|$|(?= (by|before|in|for|with|this|and)\b))"#),
        Pattern(#"^(get|go|reach|hit|be)\b( (back|down|up))?( (to|at|under|below))? \d[\d.]* ?\#(pounds)?$"#),
    ]
    private static let another = Pattern(#"\b(dog|cat|puppy|kitten|horse|pet|son|daughter|husband|wife|mom|dad)s?\b"#)

    /// Your own weight, or another number that Health keeps, going by the words. What is lifted is in
    /// pounds too, and it must never be written over by what you weigh, so in
    /// doubt it is neither.
    static func health(in title: String, unit: String) -> HealthNumber? {
        let wish = read(title, from: .now)
        guard !another.matches(wish.words) else { return nil }
        switch trail(for: wish)?.id {
        case "bodyfat": return unit == "%" ? .fat : nil
        case "weight", "gain": return ["lb", "kg"].contains(unit) && ownWeight.contains { $0.matches(wish.words) } ? .weight : nil
        case "vo2": return unit == Climb.Number.vo2 ? .vo2 : nil
        case "allsteps": return unit == "steps" ? .steps : nil
        case "nights": return unit == Climb.Number.average ? .sleep : nil
        default: return nil
        }
    }
}
