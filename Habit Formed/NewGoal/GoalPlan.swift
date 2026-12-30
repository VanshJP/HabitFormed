import SwiftUI

/// The plan: what you want and by when, how many steps that is, and each of
/// them. All of it can be tapped and changed, and none has to be.
struct GoalPlan: View {
    var draft: GoalDraft
    var start: (Date) -> Void

    @State private var editing: Climb.Leg?
    /// The step as it was when it was opened.
    @State private var opened: Climb.Leg?
    @State private var pickingDay = false
    @Environment(\.palette) private var palette

    var body: some View {
        if let plan = draft.plan {
            ScrollView {
                VStack(spacing: 0) {
                    sentence(plan)
                    let steps = plan.legs.reduce(0) { $0 + max($1.times, 1) }
                    WheelFace(drums: Drums(Double(steps)), unit: 78)
                        .frame(height: 178)
                        .motion(Motion.roll, value: steps)
                        .accessibilityElement()
                        .accessibilityLabel("\(steps) steps")
                    // How many it takes to reach a number is a guess.
                    Text(steps == 1 ? "step" : plan.legs.contains { $0.gate != nil && $0.adds == 0 } ? "steps, more or less" : "steps")
                        .font(.face(.body)).foregroundStyle(palette.quiet).accessibilityHidden(true)
                        .padding(.bottom, 16)
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(plan.legs) { leg in
                            Button { (editing, opened) = (leg, leg) } label: {
                                PlanRow(mark: leg.id == plan.legs.first?.id ? .here : .ahead, title: leg.title, detail: leg.amount(in: plan.number))
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Changes this step")
                        }
                    }
                }
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 40)
                .padding(.bottom, 24)
                .frame(maxWidth: Metrics.column)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background { palette.panel.ignoresSafeArea() }
            .safeAreaInset(edge: .bottom) { buttons(plan) }
            .sheet(item: $editing, onDismiss: { opened.map(draft.name) }) { leg in
                LegEditor(leg: binding(to: leg), number: plan.number, remove: plan.legs.canRemove(leg) ? { remove(leg) } : nil)
            }
            .sheet(isPresented: $pickingDay) {
                DaySheet(day: Binding { plan.summitOn } set: { day in withMotion(Motion.quick) { draft.move(to: day) } })
            }
        }
    }

    private func sentence(_ plan: Plan) -> some View {
        VStack(spacing: 2) {
            Button { withMotion(Motion.quick) { draft.rethink() } } label: {
                Text(plan.title).font(.face(.title)).multilineTextAlignment(.center)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Changes the goal")

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) { numbers(plan); day(plan) }
                VStack(spacing: 0) {
                    HStack(spacing: 5) { numbers(plan) }.fixedSize()
                    day(plan)
                }
                VStack(spacing: 0) { numbers(plan); day(plan) }
            }
            .font(.face(.body))
        }
    }

    /// "from 182 lb to 173 lb"
    @ViewBuilder private func numbers(_ plan: Plan) -> some View {
        // Counting from nothing goes without saying.
        if let number = plan.number, number.start != 0 || !plan.legs.contains(where: { $0.adds > 0 }) {
            fact("from", number.text(number.start, unit: number.start != 0), hint: "Changes where it starts") {
                withMotion(Motion.quick) { draft.askStart() }
            }
        }
        // Said in the title, or worked out.
        if let number = plan.number, !plan.title.contains(where: \.isNumber) {
            fact("to", number.text(number.target), hint: "Changes the number to reach") { withMotion(Motion.quick) { draft.askTarget() } }
        }
    }

    /// "by June 30, 2027"
    private func day(_ plan: Plan) -> some View {
        fact("by", plan.summitOn.formatted(.dateTime.month(.wide).day().year()), hint: "Changes the day") { pickingDay = true }
    }

    private func fact(_ lead: String, _ words: String, hint: String, change: @escaping () -> Void) -> some View {
        Button(action: change) {
            Text("\(Text(lead).foregroundStyle(palette.quiet)) \(Text(words).underline(pattern: .dot, color: palette.quiet))")
                .contentTransition(.numericText())
                .multilineTextAlignment(.center)
                .frame(minHeight: Metrics.touch)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(hint)
    }

    private func buttons(_ plan: Plan) -> some View {
        let first = Season.nextFirst(after: .now)
        return VStack(spacing: 2) {
            Button("Start today") { start(.now) }
                .buttonStyle(.solid)
            if first < plan.summitOn {
                Button("Start \(first.formatted(.dateTime.month(.wide).day()))") { start(first) }
                    .buttonStyle(.words)
            }
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 10)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(stops: [.init(color: palette.panel.opacity(0), location: 0), .init(color: palette.panel, location: 0.18)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        }
    }

    private func binding(to leg: Climb.Leg) -> Binding<Climb.Leg> {
        Binding { draft.plan?.legs.first { $0.id == leg.id } ?? leg } set: { draft.change($0) }
    }

    private func remove(_ leg: Climb.Leg) {
        editing = nil
        withMotion(Motion.quick) { draft.remove(leg) }
    }
}
