import SwiftUI

/// The goal's name, where it stands and its day, and when the pace and the
/// day disagree, the two ways to settle it.
struct GoalHeading: View {
    var climb: Climb
    var now: Date
    var number: () -> Void
    var day: () -> Void
    var fit: () -> Void
    var move: (Date) -> Void

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(climb.title)
                .font(.face(.title))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if climb.isSummited {
                Text(climb.effort).modifier(Quiet())
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) { headline(",\u{00a0}"); dayButton }
                    VStack(alignment: .leading, spacing: 0) { headline(""); dayButton }
                }
            }
            if climb.isLate(on: now) { pace }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func headline(_ comma: String) -> some View {
        if climb.needsReadings {
            Button(action: number) {
                Text("\(Text(climb.headline).underline(pattern: .dot))\(comma)")
                    .modifier(Quiet())
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(climb.headline)
            .accessibilityHint("Changes the number")
        } else {
            Text(climb.headline + comma)
                .contentTransition(.numericText())
                .modifier(Quiet())
        }
    }

    private var dayButton: some View {
        Button(action: day) {
            Text("by \(Text(climb.summitOn.dayName).underline(pattern: .dot))")
                .modifier(Quiet())
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Changes the day")
    }

    private var pace: some View {
        let arrival = climb.arrival(from: now)
        let canFit = Calendar.current.days(from: now, to: climb.summitOn) > 0 && climb.fitted(from: now) != climb.legs
        return VStack(alignment: .leading, spacing: 0) {
            Text("At this pace, \(arrival.dayName)")
                .font(.face(.small))
                .padding(.top, 10)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 22) { choices(canFit: canFit, arrival: arrival) }
                VStack(alignment: .leading, spacing: 0) { choices(canFit: canFit, arrival: arrival) }
            }
        }
    }

    @ViewBuilder private func choices(canFit: Bool, arrival: Date) -> some View {
        if canFit {
            Button(action: fit) { Text("Fit the steps in").underline() }.buttonStyle(.words)
        }
        Button { move(arrival) } label: { Text("Move the day").underline() }.buttonStyle(.words)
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

extension Climb {
    /// What it took: "62 steps, 21 weeks".
    var effort: String {
        let taken = steps.count
        let weeks = max(1, weeks(through: summitedAt ?? .now).count)
        return "\(taken) \(taken == 1 ? "step" : "steps"), \(weeks) \(weeks == 1 ? "week" : "weeks")"
    }
}
