import SwiftUI

/// Types where a goal's number stands, onto the drums.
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
            .presentationDetents([.height(typeSize.isAccessibilitySize ? 480 : 390)])
            .presentationDragIndicator(.visible)
        }
    }
}

/// A number being typed, shown on drums as it goes in.
struct TypedNumber: View {
    var number: Climb.Number
    /// Where it stands, shown until something is typed.
    var start: Double
    var button: String
    /// It can be the same as last time.
    var takesStart = false
    var use: (Double) -> Void

    @State private var text = ""
    @FocusState private var isTyping: Bool
    @Environment(\.palette) private var palette

    private var value: Double? { number.value(typed: text) }

    var body: some View {
        let shown = value ?? start
        VStack(spacing: 0) {
            WheelFace(drums: drums(shown).since(drums(start)), unit: 74)
                .frame(height: 162)
                .motion(Motion.roll, value: shown)
                .overlay {
                    // The keyboard writes here; the drums are what is read.
                    TextField("", text: $text)
                        .accessibilityLabel(number.question)
                        .keyboardType(number.isTime ? .numbersAndPunctuation : .decimalPad)
                        .focused($isTyping)
                        .foregroundStyle(.clear).tint(.clear)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(.rect)
                }
                .contentShape(.rect)
                .onTapGesture { isTyping = true }
            Text(number.words.isEmpty ? " " : number.words).font(.face(.body)).foregroundStyle(palette.quiet)
            let given = value ?? (takesStart && text.isEmpty ? start : nil)
            Button(button) { if let given { use(given) } }
                .buttonStyle(.solid)
                .disabled(given == nil)
                .padding(.top, 14)
        }
        .onChange(of: text) { Haptics.tick() }
        .task { isTyping = true }
    }

    private func drums(_ value: Double) -> Drums {
        let isFine = text.contains(Locale.current.decimalSeparator ?? ".") || (text.isEmpty && start != start.rounded())
        return Drums(value, unit: number.isTime ? number.target >= 3_600 ? 60 : 1 : isFine ? 0.1 : 1, isTime: number.isTime)
    }
}
