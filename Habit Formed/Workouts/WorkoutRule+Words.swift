import Foundation

/// The workouts a habit's name is about, and what each is called out loud.
nonisolated extension WorkoutRule {
    private static let lifting: Set<String> = ["strength", "lift", "lifts", "lifting", "weights", "weightlifting", "gym", "dumbbells", "barbell"]
    private static let anything: Set<String> = ["workout", "workouts", "exercise", "exercising", "train", "training", "fitness"]
    private static let filler: Set<String> = stems("play session class lesson practice game match hit long short easy hard fast slow outdoor indoor daily weekly mile km k x per weekend lb kg work routine club league")
        .union(Lexicon.stops)

    private static func stems(_ words: String) -> Set<String> { Set(words.split(separator: " ").map { Words.stem(String($0)) }) }

    /// Nil unless the whole name is about working out: "Run errands" and "Walk the dog"
    /// are not.
    static func read(_ title: String) -> WorkoutRule? {
        var plain = " " + Words.plain(title) + " "
        for (said, word) in [(" jump rope ", " jumprope "), (" martial arts ", " karate "), (" interval training ", " hiit "), (" cross training ", " crossfit "),
                             (" weight training ", " weights "), (" weight lifting ", " weights ")] {
            plain = plain.replacingOccurrences(of: said, with: word)
        }
        var bases: Set<Base> = [], picked: Set<UInt> = [], isAny = false
        for word in Words.of(plain) where word.value == nil {
            if word.text == "cardio" || word.text == "aerobics" { bases.insert(.cardio); continue }
            if lifting.contains(word.text) { bases.insert(.strength); continue }
            if anything.contains(word.text) { isAny = true; continue }
            let kinds = WorkoutKind.all.filter { $0.titleWords.contains { Words.stem($0) == word.stem } }
            if kinds.isEmpty, !filler.contains(word.stem) { return nil }
            picked.formUnion(kinds.map(\.id))
        }
        if bases.count > 1 { return WorkoutRule(.any, picked: picked.filter { !WorkoutRule(.any).counts(WorkoutKind(id: $0)) }) }
        if let base = bases.first { return WorkoutRule(base, picked: picked.filter { !WorkoutRule(base).counts(WorkoutKind(id: $0)) }) }
        if !picked.isEmpty { return WorkoutRule(nil, picked: picked) }
        return isAny ? WorkoutRule(.any) : nil
    }

    /// The words that mean it was done.
    var spoken: [String] {
        let general: [String] = switch base {
        case nil: []
        case .any: ["cardio", "strength", "lift", "gym", "workout", "exercise", "train"]
        case .cardio: ["cardio"]
        case .strength: ["strength", "lift", "gym", "workout", "weights"]
        }
        return general + Set(WorkoutKind.all.filter(counts).flatMap { base == nil ? $0.titleWords : $0.words }).sorted()
    }

    /// For the on-device model, which is told what each habit is.
    var examples: String {
        switch base {
        case .any: "any workout or sport"
        case .cardio: "running, pickleball, cycling, swimming or another sport"
        case .strength: "lifting weights, the gym, HIIT or core"
        case nil: kinds.prefix(6).map { $0.name.lowercased() }.joined(separator: ", ")
        }
    }
}
