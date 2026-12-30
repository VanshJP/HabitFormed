import SwiftUI

/// Today's step, on its key. Press it and it is logged; press it again and it
/// is taken back. A number that is only typed has a key too, which asks for it.
struct KeyTouch: View {
    var ask: Ask
    var home: HomeModel
    var isResting = false
    /// On its goal's own page, which says the goal already.
    var isAlone = false
    /// Types the number.
    var type: () -> Void

    @State private var isPressed = false
    /// Kept down until what was written reaches the screen, or it would start
    /// to rise first.
    @State private var isHeld = false

    var body: some View {
        let isDown = ask.isDone || isPressed || isHeld, isLit = ask.isDone || !ask.isNumber && isDown
        Button(action: tap) {
            StepKey(words: ask.label, detail: isAlone ? nil : ask.goalLine, press: isDown ? 1 : 0, lamp: isLit ? 1 : 0, isResting: isResting)
                // Down as fast as a finger, up on its own spring.
                .motion(isDown ? Motion.press : Motion.lift, value: isDown)
                .contentShape(.rect)
        }
        .buttonStyle(Pressed(change: press))
        .onChange(of: ask) { isHeld = false }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([ask.title, ask.goalLine].compactMap(\.self).joined(separator: ", "))
        .accessibilityValue(ask.isNumber ? ask.dial.short : ask.isDone ? "Done" : "Not done")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, tap)
    }

    private func press(_ isDown: Bool) {
        guard !ask.isClosed else { return }
        isPressed = isDown
        guard isDown else { return }
        Haptics.ready()
        if !ask.isDone { Haptics.press() }
    }

    private func tap() {
        guard !ask.isClosed else { return Haptics.refuse() }
        guard !ask.isNumber else { return type() }
        guard !ask.isDone else {
            Haptics.lift()
            return home.takeBack(ask)
        }
        isHeld = true
        home.take(ask)
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            isHeld = false
        }
    }
}
