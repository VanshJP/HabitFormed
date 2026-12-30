import SwiftUI

/// The plan: what is behind folded into one line, the step for now, then the
/// rest. Every step is changed by tapping it.
struct PlanList: View {
    var climb: Climb
    var now: Date
    var edit: (Climb.Leg) -> Void
    var add: () -> Void
    var check: (Climb.Leg, _ isDone: Bool) -> Void
    var move: (Climb.Leg, Int) -> Void
    var startToday: () -> Void

    @State private var showsDone = false
    @Environment(\.palette) private var palette

    var body: some View {
        let here = here
        let behind = Array(climb.legs.prefix { climb.isDone($0) && $0.id != here?.id })
        VStack(alignment: .leading, spacing: 0) {
            if !behind.isEmpty {
                Button { withMotion(Motion.quick) { showsDone.toggle() } } label: {
                    PlanRow(mark: .behind, title: "\(behind.count) done")
                }
                .buttonStyle(.plain)
                .accessibilityValue(showsDone ? "Open" : "Folded")
                if showsDone { ForEach(behind) { row($0, mark: .behind) } }
            }
            ForEach(climb.legs.dropFirst(behind.count)) { leg in
                row(leg, mark: leg.id == here?.id ? .here : climb.isDone(leg) ? .behind : .ahead)
            }
            // A new step would open a reached goal again.
            if !climb.isSummited {
                Button(action: add) { PlanRow(mark: .new, title: "Add a step") }.buttonStyle(.plain)
            }
        }
    }

    /// The leg of today's step, even once that was its last.
    private var here: Climb.Leg? {
        switch climb.day(now) {
        case .asks(let leg), .done(let leg): leg
        default: climb.currentLeg
        }
    }

    private func row(_ leg: Climb.Leg, mark: PlanRow<EmptyView>.Mark) -> some View {
        let isDone = climb.isDone(leg)
        // A one-off can be done ahead of its turn, or taken back.
        let canCheck = leg.isOnce && leg.gate == nil && !climb.isSummited && !climb.isSummitLeg(leg)
        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Button { edit(leg) } label: { PlanRow(mark: mark, title: leg.title, detail: detail(leg, mark)) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Changes this step")
                if mark == .here { more(leg).padding(.leading, 31) }
            }
            if canCheck {
                Button { check(leg, isDone) } label: {
                    Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 26, weight: .regular))
                        .foregroundStyle(isDone ? palette.flag : palette.quiet)
                        .frame(width: Metrics.touch, height: 48)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(leg.title)
                .accessibilityValue(isDone ? "Done" : "Not done")
            }
        }
        .contextMenu { menu(leg) }
    }

    /// Under the step for now: why there is none today, and Apple Health.
    @ViewBuilder private func more(_ leg: Climb.Leg) -> some View {
        if case .asleep = climb.day(now) {
            Button(action: startToday) { Text("Start today").underline() }.buttonStyle(.words)
        } else {
            HealthLine(leg: leg)
        }
    }

    private func detail(_ leg: Climb.Leg, _ mark: PlanRow<EmptyView>.Mark) -> String {
        var amount = leg.amount(in: climb.number)
        guard mark == .here else { return amount }
        if !leg.isOnce, leg.gate == nil, leg.times > 1 { amount = "\(climb.done(leg)) of \(amount)" }
        let line: String? = switch climb.day(now) {
        case .rests(let until): "Next \(when(until))"
        case .waits(let day): "Waits for \(day.dayName)"
        case .asleep(let until): "Starts \(until.dayName)"
        case .asks: leg.note.isEmpty ? nil : leg.note
        case .done, .summited: nil
        }
        return [amount, line].compactMap(\.self).joined(separator: "\n")
    }

    private func when(_ date: Date) -> String {
        let days = Calendar.current.days(from: now, to: date)
        if days <= 1 { return "tomorrow" }
        return days < 7 ? "on \(date.formatted(.dateTime.weekday(.wide)))" : "on \(date.dayName)"
    }

    /// In ink, since orange is kept for you.
    @ViewBuilder private func menu(_ leg: Climb.Leg) -> some View {
        Group {
            if climb.legs.canMove(leg.id, by: -1) { Button("Move earlier", systemImage: "arrow.up") { move(leg, -1) } }
            if climb.legs.canMove(leg.id, by: 1) { Button("Move later", systemImage: "arrow.down") { move(leg, 1) } }
            Button("Change", systemImage: "pencil") { edit(leg) }
        }
        .tint(palette.ink)
    }
}
