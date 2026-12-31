import SwiftUI

/// Who checks a step off, or says where a number is. A switch where Apple Health
/// can, which says what it would have to see.
struct HealthLine: View {
    /// What Health would do. Nil for what it cannot see.
    private var words: String?
    private var share: HealthWatch.Share
    @Binding private var isOn: Bool
    @AppStorage private var isAllowed: Bool

    init(kind: HealthKind?, isOn: Binding<Bool>) { self.init(kind.map { "Count \($0.words) from Apple Health" }, .activity, isOn) }

    init(number: HealthNumber?, isOn: Binding<Bool>) { self.init(number.map { "Read your \($0.words) from Apple Health" }, .body, isOn) }

    private init(_ words: String?, _ share: HealthWatch.Share, _ isOn: Binding<Bool>) {
        (self.words, self.share) = (words, share)
        _isOn = isOn
        _isAllowed = AppStorage(wrappedValue: false, share.key)
    }

    var body: some View {
        if let words, HealthWatch.isAvailable {
            Toggle(words, isOn: Binding(get: { isOn && isAllowed }, set: turn))
                .toggleStyle(InkSwitch())
        }
    }

    /// Health never says whether reading was allowed, only that it asked.
    private func turn(_ on: Bool) {
        Haptics.tick()
        guard on, !isAllowed else { return isOn = on }
        Task {
            await HealthWatch.allow(share)
            if isAllowed { isOn = true }
        }
    }
}

/// The same for a goal that is made already, on its own page.
struct GoalHealthLine: View {
    var goal: Goal
    var leg: Climb.Leg

    /// Turned off, a step may no longer say what Health would see of it.
    @State private var kind: HealthKind?

    var body: some View {
        HealthLine(kind: kind ?? leg.health ?? (leg.isOnce ? nil : Lexicon.health(in: leg.title)), isOn: Binding(get: { leg.health != nil }, set: turn))
            .onAppear { kind = leg.health }
    }

    private func turn(_ on: Bool) {
        kind = kind ?? leg.health ?? Lexicon.health(in: leg.title)
        goal.count(leg.id, from: on ? kind : nil)
        Store.didChange()
        if on { HealthWatch.sync() }
    }
}

/// The same for a number that is given by hand otherwise.
struct GoalNumberLine: View {
    var goal: Goal

    var body: some View {
        HealthLine(number: goal.health ?? Guide.health(in: goal.title, unit: goal.unit), isOn: Binding(get: { goal.health != nil }, set: turn))
    }

    private func turn(_ on: Bool) {
        goal.health = on ? Guide.health(in: goal.title, unit: goal.unit) : nil
        Store.didChange()
        if on { HealthWatch.sync() }
    }
}

/// On is ink, like everything else that is picked.
private struct InkSwitch: ToggleStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 12) {
                configuration.label
                    .font(.face(.body))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Capsule()
                    .fill(palette.ink.opacity(configuration.isOn ? 1 : 0.22))
                    .frame(width: 48, height: 28)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) { Circle().fill(palette.panel).padding(3) }
                    .motion(Motion.quick, value: configuration.isOn)
            }
            .frame(minHeight: Metrics.touch)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

private extension HealthKind {
    /// "Count runs from Apple Health".
    var words: String {
        switch self {
        case .run: "runs"
        case .walk: "walks"
        case .hike: "hikes"
        case .ride: "bike rides"
        case .swim: "swims"
        case .strength: "strength workouts"
        case .yoga: "yoga"
        case .mindful: "mindful minutes"
        }
    }
}

private extension HealthNumber {
    /// "Read your weight from Apple Health".
    var words: String { self == .weight ? "weight" : "body fat" }
}
