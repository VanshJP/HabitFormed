import SwiftUI

/// The goal's name, where it stands and its day, how often it is done and what
/// it is for. What is underlined is changed by tapping it.
struct GoalHeading: View {
    var climb: Climb
    /// What it took, once it is done.
    var effort: String
    var now: Date
    var home: HomeModel
    @Binding var partOf: UUID?
    /// The goals it can be for.
    var wholes: [Climb]
    var day: () -> Void
    var often: () -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(climb.title)
                .font(.face(.title))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if climb.isSummited {
                Text(effort).modifier(Quiet())
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) { headline(",\u{00a0}"); last }
                    VStack(alignment: .leading, spacing: 0) { headline(""); last }
                }
            }
            if !climb.isSummited, !wholes.isEmpty { PartMenu(partOf: $partOf, wholes: wholes).foregroundStyle(palette.quiet) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func headline(_ comma: String) -> some View {
        // Where a number stands is on its instrument, but a scale is read to the nearest line.
        let words = climb.number != nil ? climb.toGo : climb.isAhead(on: now) ? climb.line(on: now) ?? "" : climb.headline
        if let number = climb.number, let ask = [climb].board(on: now).scales.first {
            HStack(spacing: 0) {
                WeightNow(ask: ask, home: home) { "\(number.text(abs(number.target - $0))) to go" }
                Text(comma)
            }
            .modifier(Quiet())
        } else if !words.isEmpty {
            Text(words + comma)
                .contentTransition(.numericText())
                .modifier(Quiet())
        }
    }

    /// The day it is for, or how often, for what has no last day.
    @ViewBuilder private var last: some View {
        if climb.legs.count == 1, let leg = climb.legs.first, leg.goesOn {
            change(Text(leg.amount(in: nil).lowercased()).underline(pattern: .dot), hint: "Changes how often", often)
        } else {
            change(Text("by \(Text(climb.summitOn.dayName).underline(pattern: .dot))"), hint: "Changes the day", day)
        }
    }

    private func change(_ words: Text, hint: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) { words.modifier(Quiet()).contentShape(.rect) }
            .buttonStyle(.plain)
            .accessibilityHint(hint)
    }

    private struct Quiet: ViewModifier {
        @Environment(\.palette) private var palette

        func body(content: Content) -> some View {
            content
                .font(.face(.body))
                .foregroundStyle(palette.quiet)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: Metrics.touch, alignment: .leading)
        }
    }
}

extension [Climb] {
    /// What a goal took, with all that was for it: "62 steps, 21 weeks".
    func effort(of goal: Climb) -> String {
        let taken = ([goal] + parts(of: goal.id)).reduce(0) { $0 + $1.steps.count }
        let weeks = Swift.max(1, goal.weeks(through: goal.summitedAt ?? .now).count)
        let time = "\(weeks) \(weeks == 1 ? "week" : "weeks")"
        return taken == 0 ? time : "\(taken) \(taken == 1 ? "step" : "steps"), \(time)"
    }
}
