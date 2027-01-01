import SwiftUI

extension View {
    /// Asks where a goal's number is now.
    func asksNumber(_ climb: Binding<Climb?>, save: @escaping (Climb, Double) -> Void) -> some View {
        sheet(item: climb) { climb in
            if let number = climb.number { NumberSheet(climb: climb, number: number) { save(climb, $0) } }
        }
    }
}

/// Where a goal's number is: dialed from where it was, or typed.
struct NumberSheet: View {
    let climb: Climb
    let number: Climb.Number
    let save: (Double) -> Void

    /// Nothing until it is given, when nobody has said where it is.
    @State private var value: Double?
    @State private var text: String
    /// It is made again for a number that is typed, and never while it is dragged, or the
    /// marks would move under the needle.
    @State private var ruler: Ruler
    @State private var selection: TextSelection?
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var size = 60.0

    init(climb: Climb, number: Climb.Number, save: @escaping (Double) -> Void) {
        (self.climb, self.number, self.save) = (climb, number, save)
        let value = climb.isUnsaid ? nil : climb.numberNow
        _value = State(initialValue: value)
        _ruler = State(initialValue: Ruler(number, near: Self.start(climb, number), isLift: climb.isLift))
        _text = State(initialValue: value.map { number.text($0, unit: false) } ?? "")
    }

    /// Where the needle waits. When nobody has said where a number is, that is its goal, or
    /// nothing for what is counted up.
    private static func start(_ climb: Climb, _ number: Climb.Number) -> Double {
        climb.isUnsaid && number.start != 0 ? number.target : climb.numberNow
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text(number.question).font(.subheadline).foregroundStyle(.secondary).minimumScaleFactor(0.7)
                figure
                RulerDial(ruler: ruler, number: number, value: $value, start: Self.start(climb, number)) { isTyping = false }
                    .padding(.top, 14)
                Text("Goal \(number.text(number.target))").font(.footnote).foregroundStyle(.secondary).monospacedDigit().padding(.top, 10)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.top, 8)
            .lineLimit(1)
            // The keyboard has half the screen.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .navigationTitle(climb.numberName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: done).disabled(value == nil) }
            }
        }
        .presentationDetents([.height(typeSize.isAccessibilitySize ? 400 : 300)])
        .presentationDragIndicator(.hidden)
        .presentationBackground(Color(.systemBackground))
        .onAppear { if value == nil { isTyping = true } }
        .onChange(of: text) {
            guard isTyping else { return }
            value = typed
            ruler = Ruler(number, near: typed ?? Self.start(climb, number), isLift: climb.isLift)
        }
        .onChange(of: value) { if !isTyping { show() } }
        .onChange(of: isTyping) {
            // What is typed takes the place of what was there.
            if isTyping { selection = text.isEmpty ? nil : TextSelection(range: text.startIndex..<text.endIndex) } else { show() }
        }
    }

    private var figure: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            if number.isMoney { sign(number.unit) }
            TextField("\u{2013}", text: $text, selection: $selection)
                .font(.system(size: size, weight: .semibold))
                .monospacedDigit()
                .keyboardType(number.isTime ? .numbersAndPunctuation : .decimalPad)
                .focused($isTyping)
                .submitLabel(.done)
                .onSubmit { isTyping = false }
                .multilineTextAlignment(.center)
                .fixedSize()
                .accessibilityLabel(climb.numberName)
            // "How many users now?" has said it.
            if !number.isMoney, !number.isTime, !number.unit.isEmpty, !number.question.contains(number.unit) { sign(number.unit) }
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
        .onTapGesture { isTyping = true }
    }

    private func sign(_ text: String) -> some View {
        Text(text).font(.system(size: size * 0.45, weight: .medium)).foregroundStyle(.secondary).accessibilityHidden(true)
    }

    /// Nothing that can be read as a number is nothing.
    private var typed: Double? { number.value(typed: text.trimmed).flatMap { $0 >= 0 ? $0 : nil } }

    private func show() { text = value.map { number.text($0, unit: false) } ?? "" }

    private func done() {
        guard let value else { return }
        save(value)
        dismiss()
    }
}
