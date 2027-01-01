import HealthKit

/// A kind of workout, by Apple Health's own number for it. One that Apple adds later
/// has no name here yet, and is a workout all the same.
nonisolated struct WorkoutKind: Hashable, Identifiable, Sendable {
    enum Group: CaseIterable, Sendable {
        case cardio, strength, other
        /// Recorded as workouts, and not what anyone means by one.
        case quiet
    }

    let id: UInt

    init(id: UInt) { self.id = id }
    init(_ type: HKWorkoutActivityType) { id = type.rawValue }

    private struct Entry {
        var type: HKWorkoutActivityType
        var name: String
        /// On a tile, where kinds alike are one.
        var short: String
        var group: Group
        /// What it is called, in a habit's name and out loud.
        var words: [String]
        /// Also words for other things ("boxed up the flat"), so only read in a habit's name.
        var titleWords: [String]

        init(_ type: HKWorkoutActivityType, _ name: String, short: String? = nil, _ group: Group, _ words: String = "", title: String = "") {
            (self.type, self.name, self.short, self.group) = (type, name, short ?? name, group)
            (self.words, titleWords) = (words.split(separator: " ").map(String.init), title.split(separator: " ").map(String.init))
        }
    }

    var name: String { Self.entries[id]?.name ?? "Another workout" }
    /// "Run", "Strength".
    var short: String { Self.entries[id]?.short ?? "Workout" }
    var group: Group { Self.entries[id]?.group ?? .other }
    var isNamed: Bool { id != HKWorkoutActivityType.other.rawValue && Self.entries[id] != nil }
    var words: [String] { Self.entries[id]?.words ?? [] }
    var titleWords: [String] { words + (Self.entries[id]?.titleWords ?? []) }

    /// Every kind with a name, by its name.
    static let all: [WorkoutKind] = table.map { WorkoutKind($0.type) }.sorted { $0.name < $1.name }

    private static let entries = Dictionary(table.map { ($0.type.rawValue, $0) }, uniquingKeysWith: { first, _ in first })

    private static let table: [Entry] = [
        .init(.running, "Run", .cardio, "run jog treadmill"),
        .init(.pickleball, "Pickleball", .cardio, "pickleball"),
        .init(.cycling, "Cycling", .cardio, "bike cycle peloton", title: "ride spin"),
        .init(.swimming, "Swim", .cardio, "swim"),
        .init(.rowing, "Rowing", .cardio, title: "row"),
        .init(.elliptical, "Elliptical", .cardio, "elliptical"),
        .init(.stairClimbing, "Stair stepper", short: "Stairs", .cardio, "stairmaster", title: "stairs"),
        .init(.stairs, "Stairs", .cardio, title: "stairs"),
        .init(.stepTraining, "Step training", .cardio),
        .init(.hiking, "Hike", .cardio, "hike"),
        .init(.mixedCardio, "Mixed cardio", short: "Cardio", .cardio),
        .init(.jumpRope, "Jump rope", .cardio, "jumprope"),
        .init(.cardioDance, "Cardio dance", short: "Dance", .cardio, "zumba", title: "dance"),
        .init(.socialDance, "Social dance", short: "Dance", .cardio, title: "dance"),
        .init(.tennis, "Tennis", .cardio, "tennis"),
        .init(.tableTennis, "Table tennis", .cardio),
        .init(.badminton, "Badminton", .cardio, "badminton"),
        .init(.squash, "Squash", .cardio, title: "squash"),
        .init(.racquetball, "Racquetball", .cardio, "racquetball"),
        .init(.basketball, "Basketball", .cardio, "basketball"),
        .init(.soccer, "Soccer", .cardio, "soccer"),
        .init(.volleyball, "Volleyball", .cardio, "volleyball"),
        .init(.americanFootball, "Football", .cardio, title: "football"),
        .init(.australianFootball, "Australian football", .cardio),
        .init(.rugby, "Rugby", .cardio, "rugby"),
        .init(.hockey, "Hockey", .cardio, "hockey"),
        .init(.lacrosse, "Lacrosse", .cardio, "lacrosse"),
        .init(.handball, "Handball", .cardio, "handball"),
        .init(.trackAndField, "Track and field", .cardio),
        .init(.boxing, "Boxing", .cardio, title: "boxing"),
        .init(.kickboxing, "Kickboxing", .cardio, "kickboxing"),
        .init(.martialArts, "Martial arts", .cardio, "bjj karate judo mma taekwondo", title: "jiu jitsu muay thai"),
        .init(.skatingSports, "Skating", .cardio, title: "skate"),
        .init(.crossCountrySkiing, "Cross country skiing", short: "Skiing", .cardio),
        .init(.downhillSkiing, "Skiing", .cardio, "ski"),
        .init(.snowboarding, "Snowboarding", .cardio, "snowboard"),
        .init(.paddleSports, "Paddling", .cardio, "kayak paddleboard", title: "paddle canoe"),
        .init(.surfingSports, "Surfing", .cardio, title: "surf"),
        .init(.waterFitness, "Water fitness", .cardio),
        .init(.waterPolo, "Water polo", .cardio),
        .init(.swimBikeRun, "Multisport", .cardio, "triathlon"),
        .init(.handCycling, "Hand cycling", .cardio),
        .init(.wheelchairRunPace, "Wheelchair, run pace", short: "Wheelchair", .cardio),
        .init(.discSports, "Disc sports", .cardio, title: "frisbee"),
        .init(.fitnessGaming, "Fitness gaming", .cardio),

        .init(.traditionalStrengthTraining, "Traditional strength", short: "Strength", .strength),
        .init(.functionalStrengthTraining, "Functional strength", short: "Strength", .strength, "crossfit"),
        .init(.highIntensityIntervalTraining, "HIIT", .strength, "hiit crossfit tabata"),
        .init(.coreTraining, "Core", .strength, title: "core abs"),
        .init(.crossTraining, "Cross training", .strength, "crossfit"),

        .init(.yoga, "Yoga", .other, "yoga"),
        .init(.pilates, "Pilates", .other, "pilates"),
        .init(.barre, "Barre", .other, "barre"),
        .init(.taiChi, "Tai chi", .other),
        .init(.climbing, "Climbing", .other, "bouldering", title: "climb"),
        .init(.golf, "Golf", .other, "golf"),
        .init(.gymnastics, "Gymnastics", .other, "gymnastics"),
        .init(.wrestling, "Wrestling", .other, "wrestling"),
        .init(.fencing, "Fencing", .other),
        .init(.baseball, "Baseball", .other, "baseball"),
        .init(.softball, "Softball", .other, "softball"),
        .init(.cricket, "Cricket", .other),
        .init(.bowling, "Bowling", .other),
        .init(.equestrianSports, "Horse riding", .other),
        .init(.snowSports, "Snow sports", .other),
        .init(.waterSports, "Water sports", .other),
        .init(.underwaterDiving, "Diving", .other),
        .init(.sailing, "Sailing", .other),
        .init(.play, "Play", .other),
        .init(.other, "Another workout", short: "Workout", .other),

        .init(.walking, "Walk", .quiet, title: "walk"),
        .init(.wheelchairWalkPace, "Wheelchair, walk pace", short: "Wheelchair", .quiet),
        .init(.flexibility, "Stretching", .quiet, title: "stretch"),
        .init(.mindAndBody, "Mind and body", .quiet),
        .init(.preparationAndRecovery, "Recovery", .quiet),
        .init(.cooldown, "Cooldown", .quiet),
        .init(.archery, "Archery", .quiet),
        .init(.curling, "Curling", .quiet),
        .init(.fishing, "Fishing", .quiet),
        .init(.hunting, "Hunting", .quiet),
        .init(.transition, "Transition", .quiet),
    ]
}
