import SwiftUI

/// A ruler that runs under a needle. It is dragged or thrown, and stops on a mark.
struct RulerDial: View {
    var ruler: Ruler
    var number: Climb.Number
    /// Nil until it is moved, when nobody has said where the number is.
    @Binding var value: Double?
    /// Where it waits until then.
    var start: Double
    var touched: () -> Void

    @State private var position: ScrollPosition
    @State private var offset: CGFloat
    @State private var isMoving = false
    @ScaledMetric(relativeTo: .caption) private var height = 64.0

    private static let gap: CGFloat = 10

    init(ruler: Ruler, number: Climb.Number, value: Binding<Double?>, start: Double, touched: @escaping () -> Void) {
        (self.ruler, self.number, self.start, self.touched, _value) = (ruler, number, start, touched, value)
        let x = ruler.place(of: value.wrappedValue ?? start) * Self.gap
        _position = State(initialValue: ScrollPosition(x: x))
        _offset = State(initialValue: x)
    }

    var body: some View {
        ScrollView(.horizontal) {
            Color.clear
                .containerRelativeFrame(.horizontal) { width, _ in width + CGFloat(ruler.marks) * Self.gap }
                .frame(height: height)
        }
        .scrollIndicators(.hidden)
        .scrollPosition($position)
        .scrollTargetBehavior(OnMarks(gap: Self.gap))
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.x } action: { move(from: $0, to: $1) }
        .onScrollPhaseChange { _, phase in
            if phase == .interacting { touched() }
            // What is saved is what the needle came to rest on.
            if isMoving, phase == .idle { value = ruler.value(at: Int((offset / Self.gap).rounded())) }
            isMoving = phase == .interacting || phase == .decelerating
        }
        .onChange(of: value) { if !isMoving { withMotion(AppMotion.settle) { go() } } }
        .onChange(of: ruler) { go() }
        .background(alignment: .top) { marks }
        .overlay(alignment: .top) { Capsule().fill(Color.accentColor).frame(width: 4, height: 36).allowsHitTesting(false) }
        .accessibilityElement()
        .accessibilityLabel("Dial")
        .accessibilityValue(value.map { number.text($0) } ?? "Not set")
        .accessibilityAdjustableAction { way in
            let mark = Int(ruler.place(of: value ?? start).rounded())
            touched()
            value = ruler.value(at: way == .increment ? mark + 1 : mark - 1)
        }
    }

    private func go() { position.scrollTo(x: ruler.place(of: value ?? start) * Self.gap) }

    private func move(from old: CGFloat, to new: CGFloat) {
        offset = new
        guard isMoving else { return }
        let mark = Int((new / Self.gap).rounded())
        guard mark != Int((old / Self.gap).rounded()), (0...ruler.marks).contains(mark) else { return }
        value = ruler.value(at: mark)
        Haptics.selection()
    }

    /// Only the marks in sight are drawn.
    private var marks: some View {
        Canvas { context, size in
            let middle = size.width / 2, gap = Self.gap
            func x(_ place: Double) -> CGFloat { middle + place * gap - offset }
            func label(_ value: Double, at x: CGFloat, _ style: some ShapeStyle, isGoal: Bool) {
                let text = Text(number.text(value, unit: false)).font(.caption.monospacedDigit().weight(isGoal ? .semibold : .regular)).foregroundStyle(style)
                context.draw(text, at: CGPoint(x: x, y: 40), anchor: .top)
            }
            func line(at x: CGFloat, height: CGFloat, _ shading: GraphicsContext.Shading) {
                context.fill(Path(roundedRect: CGRect(x: x - 1, y: 0, width: 2, height: height), cornerRadius: 1), with: shading)
            }
            let goal = x(ruler.place(of: number.target))
            let first = max(Int(((offset - middle) / gap).rounded(.down)) - 6, 0), last = min(Int(((offset + middle) / gap).rounded(.up)) + 6, ruler.marks)
            guard first <= last else { return }
            for mark in first...last {
                let at = x(Double(mark)), isLabelled = mark % ruler.labelled == 0
                line(at: at, height: isLabelled ? 26 : mark % (ruler.labelled / 2) == 0 ? 20 : 14, .style(isLabelled ? HierarchicalShapeStyle.secondary : .tertiary))
                if isLabelled, abs(at - goal) > 48 { label(ruler.value(at: mark), at: at, .secondary, isGoal: false) }
            }
            line(at: goal, height: 26, .style(.tint))
            label(number.target, at: goal, .tint, isGoal: true)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Comes to rest on a mark.
private struct OnMarks: ScrollTargetBehavior {
    var gap: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.x = (target.rect.minX / gap).rounded() * gap
    }
}
