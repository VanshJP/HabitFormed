import SwiftUI

/// "What do you want from 2027?", or for a goal of theirs what they will do for
/// it. What it will be at Home comes up as it is
/// typed: a key for something you do, drums for a number. All that is said of
/// it can be tapped and changed, and none has to be.
struct GoalQuestion: View {
    @Bindable var draft: GoalDraft
    /// Made from the page of the goal it is for.
    var isPart = false
    var wholes: [Climb]
    var next: () -> Void

    @State private var pickingDay = false
    @FocusState private var isTyping: Bool
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Text(isPart ? "What will you do for it?" : "What do you want from \(String(Season.upcoming(from: .now)))?")
                .font(.face(.body)).foregroundStyle(palette.quiet)
                .accessibilityAddTraits(.isHeader)
            field.padding(.top, 8)
            // What is picked stays under the finger, whatever comes up below it.
            Spacer(minLength: 10).frame(maxHeight: draft.hasPace || draft.plan == nil ? 26 : .infinity)
            VStack(spacing: 24) {
                preview.frame(minHeight: draft.hasPace ? StepKey.height : nil)
                VStack(alignment: draft.hasPace ? .leading : .center, spacing: 2) { facts }
            }
            .frame(maxWidth: Metrics.bench)
            Spacer(minLength: 10)
            Button(draft.plan?.number != nil && draft.step == nil ? "Next" : "Start", action: next)
                .buttonStyle(.solid)
                .disabled(draft.plan == nil)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, Metrics.margin)
        .padding(.top, 44)
        .padding(.bottom, 14)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear { isTyping = true }
        .sheet(isPresented: $pickingDay) {
            DaySheet(day: Binding { draft.plan?.summitOn ?? .now } set: { day in withMotion(Motion.quick) { draft.pick(day: day) } })
        }
    }

    // MARK: - What it will be

    @ViewBuilder private var preview: some View {
        if let number = draft.plan?.number, draft.step == nil {
            // Only what they typed: a target supposed for them is not shown as theirs.
            if let aim = draft.aim {
                WheelFace(drums: Drums(aim, isTime: number.isTime), unit: 54)
                    .frame(height: 1.5 * 54)
                    .accessibilityElement()
                    .accessibilityLabel(number.text(aim))
            }
        } else {
            let group = draft.group, key = group?.keys.first
            VStack(spacing: 12) {
                // For another goal it is only a key, under that one's name.
                if let group, draft.partOf == nil { GoalRow(row: group.row) {}.allowsHitTesting(false) }
                if group == nil || key != nil {
                    // Blank and down until there is something to do.
                    StepKey(words: (draft.partOf == nil ? key?.did : key?.title) ?? "", detail: draft.partOf == nil ? nil : key?.detail,
                            press: key == nil ? 1 : 0, lamp: 0, isPart: true)
                        .contentTransition(.opacity)
                        .motion(Motion.lift, value: key == nil)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityHidden(group == nil)
        }
    }

    @ViewBuilder private var facts: some View {
        if let plan = draft.plan {
            if draft.hasPace, let step = draft.step {
                PerWeekPicker(perWeek: Binding { step.perWeek } set: { count in withMotion(Motion.quick) { draft.pick(perWeek: count) } })
            }
            // One thing to change on a line, or two read as one sentence.
            if draft.step?.goesOn != true { day(plan) }
            if draft.hasPace { PartMenu(partOf: $draft.partOf, wholes: wholes) }
        }
    }

    /// "by December 31, 2027"
    private func day(_ plan: Plan) -> some View {
        Button { pickingDay = true } label: {
            Text("\(Text("by").foregroundStyle(palette.quiet)) \(Text(plan.summitOn.formatted(.dateTime.month(.wide).day().year())).underline(pattern: .dot, color: palette.quiet))")
                .font(.face(.body))
                .contentTransition(.numericText())
                .frame(minHeight: Metrics.touch)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Changes the day")
    }

    private var field: some View {
        TextField("", text: $draft.text, axis: .vertical)
            .font(.face(.title))
            .lineLimit(1...3)
            .focused($isTyping)
            .textInputAutocapitalization(.sentences)
            .submitLabel(.next)
            .background { if draft.text.isEmpty { Examples() } }
            .accessibilityLabel("Your goal")
            .onChange(of: draft.text) { _, new in
                // Return in a field that wraps is a new line. Here it is "next".
                if new.contains("\n") {
                    draft.text = new.replacing("\n", with: "")
                    if draft.plan != nil { next() }
                } else {
                    withMotion(Motion.quick) { draft.look(among: wholes) }
                }
            }
    }
}

/// What other people have wanted, one after another, where the words will go.
private struct Examples: View {
    private static let all = [
        "Get 10,000 users", "Lift twice a week", "Run a half marathon", "Read 24 books",
        "Lose 20 pounds", "Post 5 videos a week", "Save $5,000", "Quit sugar",
    ]

    @State private var index = 0
    @Environment(\.palette) private var palette
    @Environment(\.accessibilityReduceMotion) private var isStill

    var body: some View {
        Text(Self.all[index])
            .font(.face(.title))
            .foregroundStyle(palette.ink.opacity(0.3))
            .fixedSize()
            .id(index)
            .transition(.opacity)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .task {
                while !isStill, !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(2.6))
                    withAnimation(Motion.quick) { index = (index + 1) % Self.all.count }
                }
            }
    }
}
