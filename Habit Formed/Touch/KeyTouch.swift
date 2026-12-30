import SwiftUI

/// Today's step, on its key. Press it and it is logged; press it again and it
/// is taken back. It works like the key of a tape deck: a push goes in past
/// where it catches, and the next one lets it out. Held, it opens its goal.
struct KeyTouch: View {
    var ask: Ask
    var home: HomeModel
    /// On the key, when that is not its own name.
    var words: String?
    /// What it says under that.
    var detail: String?
    var open: (() -> Void)?

    @State private var isPressed = false
    /// All the way in for a moment, however short the tap was.
    @State private var isSunk = false
    /// Kept down until what was written reaches the screen, or it would start
    /// to rise first.
    @State private var isHeld = false
    @State private var pressedAt = Date.distantPast
    @State private var holding: Task<Void, Never>?
    @State private var hasOpened = false

    /// The least a push takes to be seen going in.
    private static let dip = 0.12
    /// Longer than any press meant to log.
    private static let hold = 0.5

    var body: some View {
        let isIn = isPressed || isSunk, depth = isIn ? StepKey.deep : ask.isDone || isHeld ? 1 : 0
        Button(action: tap) {
            StepKey(words: words ?? ask.title, detail: detail, press: depth, lamp: ask.isDone || isHeld || isIn ? 1 : 0, isPart: true)
                // In as fast as a finger, out on its own spring.
                .motion(isIn ? Motion.press : Motion.lift, value: depth)
                .contentShape(.rect)
        }
        .buttonStyle(Pressed(change: press))
        .onChange(of: ask) { isHeld = false }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ask.title)
        .accessibilityValue([ask.isDone ? "Done" : "Not done", detail].compactMap(\.self).joined(separator: ", "))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, tap)
        .accessibilityActions { if let open { Button("Open the goal", action: open) } }
    }

    private func press(_ isDown: Bool) {
        holding?.cancel()
        guard !ask.isClosed else { return }
        isPressed = isDown
        guard isDown else { return }
        (pressedAt, hasOpened) = (.now, false)
        Haptics.ready()
        ask.isDone ? Haptics.unlatch() : Haptics.press()
        guard let open else { return }
        holding = Task {
            try? await Task.sleep(for: .seconds(Self.hold))
            guard !Task.isCancelled, isPressed else { return }
            (hasOpened, isPressed) = (true, false)
            Haptics.lift()
            open()
        }
    }

    private func tap() {
        guard !hasOpened else { return hasOpened = false }
        guard !ask.isClosed else { return Haptics.refuse() }
        let wasDone = ask.isDone, left = max(Self.dip - Date.now.timeIntervalSince(pressedAt), 0)
        (isSunk, isHeld) = (true, !wasDone)
        wasDone ? home.takeBack(ask) : home.take(ask)
        Task {
            try? await Task.sleep(for: .seconds(left))
            isSunk = false
            wasDone ? Haptics.lift() : Haptics.latch()
            try? await Task.sleep(for: .seconds(0.3))
            isHeld = false
        }
    }
}
