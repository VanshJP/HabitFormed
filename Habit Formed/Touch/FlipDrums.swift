import SwiftUI

/// A number set by hand. Each digit is a drum of its own: turn it up for more
/// and down for less, as far as you like, or tap them to type.
struct FlipDrums: View {
    var dial: Dial
    /// At least this many drums, so there is one for where it is going.
    var least = 1
    var unit: CGFloat
    /// Small, on a page that scrolls. A swipe is then the page's, and only a
    /// slower turn is the drum's; and one that goes on past a few digits meant to
    /// scroll after all, so it writes nothing.
    var isShared = false
    var set: (Double) -> Void
    var tap: () -> Void

    @State private var roller = Roller()
    @State private var held: Int?

    /// The most digits in one turn when it is shared, and the fastest one starts.
    private static let far = 3.5, slow: CGFloat = 350

    private var drums: Drums { Drums(dial, least: least) }

    var body: some View {
        RollingWheel(roller: roller, start: drums, unit: unit, grip: .each)
            .contentShape(Reach(.wheel(drums), unit: unit))
            .onTapGesture(perform: tap)
            .gesture(Slide(axis: .vertical, most: isShared ? Self.slow : .infinity, begin: begin, move: move, end: end, drop: drop))
            .onAppear { roller.set(drums) }
            .onChange(of: dial) { if held == nil { roller.roll(to: drums) } }
    }

    private func begin(at point: CGPoint) {
        Haptics.ready()
        held = drum(at: point.x)
    }

    private func move(_ height: CGFloat) {
        guard let held else { return }
        let faces = Spin.faces(height, unit: unit)
        if isShared, abs(faces) > Self.far { return drop() }
        roller.hold(Drums(dial, least: drums.count, touched: held, by: Spin.seated(faces)))
    }

    private func drop() {
        guard held != nil else { return }
        held = nil
        roller.roll(to: drums)
    }

    private func end(_ height: CGFloat, speed: CGFloat) {
        guard let held else { return }
        self.held = nil
        let turned = Spin.landing(height, speed: speed, unit: unit)
        // Below nothing it stops at nothing.
        let value = max(dial.value + Double(turned) * drums.worth(of: held, on: dial), 0)
        guard value != dial.value else { return roller.roll(to: drums) }
        set(value)
    }

    private func drum(at x: CGFloat) -> Int {
        let across = Double((x - Bench.picture.width * unit / 2) / unit) + drums.span / 2
        return min(max(Int(across / drums.pitch), 0), drums.count - 1)
    }
}
