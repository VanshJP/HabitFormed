import SwiftUI

/// Sets where a goal's number stands: typed at once, or flipped.
struct NumberSheet: View {
    var goal: Goal
    /// What becomes of it.
    var use: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.palette) private var palette

    var body: some View {
        if let number = goal.climb.number {
            VStack(spacing: 0) {
                Text(goal.title).font(.face(.small)).foregroundStyle(palette.quiet)
                Text(number.question).font(.face(.title)).lineLimit(1).minimumScaleFactor(0.7).padding(.top, 3)
                TypedNumber(number: number, start: goal.climb.numberNow, button: "Set", takesStart: true) { value in
                    use(value)
                    dismiss()
                }
            }
            .multilineTextAlignment(.center)
            // The keyboard has half the screen, and the button must clear it.
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .padding(.horizontal, Metrics.margin)
            .padding(.top, 30)
            .padding(.bottom, 12)
            .frame(maxWidth: Metrics.column, maxHeight: .infinity, alignment: .top)
            .modifier(SheetGround())
            .panel()
            .presentationDetents([.height(typeSize.isAccessibilitySize ? 480 : 340)])
            .presentationDragIndicator(.visible)
        }
    }
}

/// A number on drums, flipped digit by digit or typed.
struct TypedNumber: View {
    var number: Climb.Number
    /// Where it stands, shown until something is typed.
    var start: Double
    var button: String
    /// It can be the same as last time.
    var takesStart = false
    /// Where it stands was read from Apple Health.
    var isFromHealth = false
    var use: (Double) -> Void

    @State private var text = ""
    @FocusState private var isTyping: Bool
    @Environment(\.palette) private var palette

    private var value: Double? { number.value(typed: text) }

    var body: some View {
        VStack(spacing: 0) {
            FlipDrums(dial: dial, least: Drums(max(number.target, start), unit: dial.unit, isTime: number.isTime).count, unit: 74) {
                text = number.typed($0)
            } tap: {
                isTyping = true
            }
            .frame(height: 162)
            .accessibilityHidden(true)
            .background {
                // The keyboard writes here; the drums are what is read.
                TextField("", text: $text)
                    .accessibilityLabel(number.question)
                    .keyboardType(number.isTime ? .numbersAndPunctuation : .decimalPad)
                    .focused($isTyping)
                    .foregroundStyle(.clear).tint(.clear)
                    .multilineTextAlignment(.center)
            }
            // "How many users now?" has said it.
            if !number.question.contains(number.words) {
                Text(isFromHealth && text.isEmpty ? "\(number.words), from Apple Health" : number.words).font(.face(.body)).foregroundStyle(palette.quiet)
            }
            let given = value ?? (takesStart && text.isEmpty ? start : nil)
            Button(button) { if let given { use(given) } }
                .buttonStyle(.solid)
                .disabled(given == nil)
                .padding(.top, 14)
        }
        .onChange(of: text) { Haptics.tick() }
        .task { isTyping = true }
    }

    /// What has changed from where it stood is yours.
    private var dial: Dial {
        let notch: Double = number.isTime ? number.target >= 3_600 ? 60 : 1 : ["lb", "kg", "%", "hours"].contains(number.unit) ? 0.1 : 1
        return Dial(value: value ?? start, notch: notch, way: .level, words: "", text: "", short: "", isTime: number.isTime, morning: start)
    }
}
