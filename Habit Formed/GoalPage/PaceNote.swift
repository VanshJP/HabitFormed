import SwiftUI

/// When a plan's pace and its day disagree, the two ways to settle it.
struct PaceNote: View {
    var climb: Climb
    var now: Date
    var fit: () -> Void
    var move: (Date) -> Void

    var body: some View {
        let arrival = climb.arrival(from: now)
        VStack(alignment: .leading, spacing: 0) {
            Text("At this pace, \(arrival.dayName)").font(.face(.small))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 22) { choices(arrival) }
                VStack(alignment: .leading, spacing: 0) { choices(arrival) }
            }
        }
    }

    @ViewBuilder private func choices(_ arrival: Date) -> some View {
        if climb.hasPlan, Calendar.current.days(from: now, to: climb.summitOn) > 0, climb.fitted(from: now) != climb.legs {
            Button(action: fit) { Text("Fit the steps in").underline() }.buttonStyle(.words)
        }
        Button { move(arrival) } label: { Text("Move the day").underline() }.buttonStyle(.words)
    }
}
