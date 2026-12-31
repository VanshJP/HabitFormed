import SwiftUI

/// "What do you want from 2027?", or for a goal of theirs what they will do for
/// it. What it will be at Home comes up as it is typed, or once it was said: a
/// key for something you do, drums for a number. All that is said of it can be
/// tapped and changed, and none has to be.
struct GoalQuestion: View {
    @Bindable var draft: GoalDraft
    var voice: GoalVoice
    /// Made from the page of the goal it is for.
    var isPart = false
    /// What was said, this one first. Nil when nobody spoke and it is typed.
    var wishes: Wishes?
    var wholes: [Climb]
    var speak: () -> Void
    var next: () -> Void
    var skip: () -> Void

    @State private var pickingDay = false
    /// Some of the page is under the foot.
    @State private var isOver = false
    @FocusState private var isTyping: Bool
    @Environment(\.palette) private var palette
    @Environment(\.openURL) private var openURL

    private var isHearing: Bool { voice.heard != nil }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    question
                    GoalField(text: $draft.text, heard: voice.heard, isTyping: $isTyping) { if draft.plan != nil { next() } }
                        .padding(.top, 6)
                        .onChange(of: draft.text) { withMotion(Motion.quick) { draft.look(among: wholes) } }
                    // Always as far down, so what is picked stays under the finger.
                    Spacer(minLength: 14).frame(maxHeight: 26)
                    VStack(spacing: 14) {
                        GoalPreview(draft: draft, isBlank: isHearing).frame(minHeight: draft.hasPace ? StepKey.height : nil)
                        if !isHearing { VStack(alignment: draft.hasPace ? .leading : .center, spacing: 2) { facts } }
                    }
                    .frame(maxWidth: Metrics.bench)
                    Spacer(minLength: 10)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, Metrics.margin)
                .padding(.top, 18)
                .frame(maxWidth: Metrics.column, minHeight: proxy.size.height)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .onScrollGeometryChange(for: Bool.self) { $0.contentSize.height - $0.visibleRect.maxY > 6 } action: { isOver = $1 }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { foot }
        .onAppear { isTyping = wishes == nil && !isHearing }
        .onChange(of: voice.ear.state) { _, state in
            // Nothing can be heard here, so it is typed.
            if state == .denied || state == .unavailable { isTyping = true }
        }
        .sheet(isPresented: $pickingDay) {
            DaySheet(day: Binding { draft.plan?.summitOn ?? .now } set: { day in withMotion(Motion.quick) { draft.pick(day: day) } })
        }
    }

    @ViewBuilder private var question: some View {
        if voice.isRefused, draft.text.isEmpty {
            Button("Turn on the microphone") { URL(string: UIApplication.openSettingsURLString).map { openURL($0) } }
                .buttonStyle(.words)
                .frame(height: 22)
        } else {
            Text(asked)
                .font(.face(.body)).foregroundStyle(palette.quiet)
                .contentTransition(.opacity)
                // Level with the button that closes it, and clear of it.
                .padding(.horizontal, 24)
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var asked: String {
        if voice.ear.isListening { return "Listening" }
        return wishes?.standing ?? (isPart ? "What will you do for it?" : "What do you want from \(String(Season.upcoming(from: .now)))?")
    }

    /// The one button, and beside it the tool to say it with.
    private var foot: some View {
        let hasMore = (wishes?.goals.count ?? 0) > 1 && !isHearing
        return VStack(spacing: 0) {
            HStack(spacing: 14) {
                Button(draft.plan?.number != nil && draft.step == nil ? "Next" : "Start", action: next)
                    .buttonStyle(.solid)
                    .disabled(draft.plan == nil || isHearing)
                RoundKey(name: voice.ear.isListening ? "Stop listening" : "Say your goal", symbol: voice.ear.isListening ? "waveform" : "mic.fill",
                         level: voice.ear.isListening ? 0.2 + 0.8 * voice.ear.level : 1, isDown: isHearing, action: speak)
            }
            if hasMore { Button("Skip this one", action: skip).buttonStyle(.words) }
        }
        .padding(.top, 8)
        .padding(.bottom, hasMore ? 0 : 8)
        .padding(.horizontal, Metrics.margin)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .background { FootGround(isEdged: isOver) }
    }

    // MARK: - What can be changed

    @ViewBuilder private var facts: some View {
        if let plan = draft.plan {
            keeper
            if draft.hasPace, let step = draft.step {
                PerWeekPicker(perWeek: Binding { step.perWeek } set: { count in withMotion(Motion.quick) { draft.pick(perWeek: count) } })
            }
            // One thing to change on a line, or two read as one sentence.
            if draft.step?.goesOn != true { day(plan) }
            if draft.hasPace { PartMenu(partOf: $draft.partOf, wholes: wholes) }
        }
    }

    /// Who checks it off, Apple Health or you, always in the same place.
    @ViewBuilder private var keeper: some View {
        if let kind = draft.step?.health, HealthWatch.isAvailable {
            HealthLine(kind: kind, isOn: Binding { draft.picksHealth ?? true } set: { draft.pick(health: $0) })
        } else if draft.healthNumber != nil, HealthWatch.isAvailable {
            HealthLine(number: draft.healthNumber, isOn: Binding { draft.picksHealth ?? true } set: { draft.pick(health: $0) })
        } else {
            Text(draft.step == nil ? "You enter this number yourself" : "You check this off yourself")
                .font(.face(.body)).foregroundStyle(palette.quiet)
                .frame(minHeight: Metrics.touch)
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
}
