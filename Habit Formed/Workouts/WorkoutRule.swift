import Foundation

/// Which workouts count for a habit: a group of them, less or plus a few, or only the
/// few. The group is kept and not what is in it, so a kind that is new to it counts.
nonisolated struct WorkoutRule: Equatable, Sendable {
    enum Base: String, CaseIterable, Identifiable, Sendable {
        case any, cardio, strength
        var id: Self { self }

        var label: String {
            switch self {
            case .any: "Any workout"
            case .cardio: "Cardio"
            case .strength: "Strength"
            }
        }
    }

    /// Nil for only what is picked.
    var base: Base?
    var picked: Set<UInt> = []
    var dropped: Set<UInt> = []

    /// In minutes. A shorter one was started by mistake, or is a warm up.
    static let shortest = 5.0

    init(_ base: Base?, picked: Set<UInt> = [], dropped: Set<UInt> = []) { (self.base, self.picked, self.dropped) = (base, picked, dropped) }

    // MARK: - What counts

    func counts(_ kind: WorkoutKind) -> Bool {
        if picked.contains(kind.id) { return true }
        if dropped.contains(kind.id) { return false }
        switch base {
        case nil: return false
        case .any: return kind.group != .quiet
        case .cardio: return kind.group == .cardio
        case .strength: return kind.group == .strength
        }
    }

    func counts(_ workout: Workout) -> Bool { workout.minutes >= Self.shortest && counts(workout.kind) }

    mutating func set(_ kind: WorkoutKind, to isOn: Bool) {
        picked.remove(kind.id)
        dropped.remove(kind.id)
        guard counts(kind) != isOn else { return }
        if isOn { picked.insert(kind.id) } else { dropped.insert(kind.id) }
    }

    /// The kinds with a name that count.
    var kinds: [WorkoutKind] { WorkoutKind.all.filter(counts) }

    /// "Cardio", "Run and Pickleball", "Cardio and HIIT, without Soccer".
    var label: String {
        func few(_ ids: Set<UInt>, or many: String) -> String { ids.count == 1 ? WorkoutKind(id: ids.first!).name : "\(ids.count) \(many)" }
        if let base {
            return base.label + (picked.isEmpty ? "" : " and \(few(picked, or: "more"))") + (dropped.isEmpty ? "" : ", without \(few(dropped, or: "kinds"))")
        }
        let names = kinds.map(\.name)
        return names.isEmpty ? "None" : names.count > 2 ? "\(names.count) kinds" : names.formatted(.list(type: .and))
    }

    // MARK: - How it is kept

    /// "cardio,+63,-41". Empty is no rule at all.
    var raw: String {
        ((base.map { [$0.rawValue] } ?? []) + picked.sorted().map { "+\($0)" } + dropped.sorted().map { "-\($0)" }).joined(separator: ",")
    }

    init?(raw: String) {
        for part in raw.split(separator: ",") {
            switch part.first {
            case "+": if let id = UInt(part.dropFirst()) { picked.insert(id) }
            case "-": if let id = UInt(part.dropFirst()) { dropped.insert(id) }
            default: base = Base(rawValue: String(part)) ?? base
            }
        }
        if base == nil, picked.isEmpty { return nil }
    }
}
