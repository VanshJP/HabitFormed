import SwiftUI

/// A new goal said out loud, on the screen that asks for one.
@Observable
final class GoalVoice {
    let ear = Ear()
    /// It is over, and is being read.
    private(set) var isReading = false

    /// What is heard so far, for as long as it is not read.
    var heard: String? { ear.isListening || isReading ? ear.words : nil }
    /// Nothing can be heard here, so it is typed.
    var isRefused: Bool { ear.state == .denied }

    /// Shows what was asked for, if anything was. Pressed again, it ends the
    /// sentence.
    func listen(among climbs: [Climb], show: (Wishes) -> Void) async {
        guard !isReading else { return }
        guard !ear.isListening else { return ear.stop() }
        WishModel.prewarm()
        guard let said = await ear.listen(vocabulary: Voice.vocabulary(climbs), isGoal: true), !said.isEmpty else { return }
        Haptics.lift()
        isReading = true
        let wishes = await Voice.hear(said, mode: .newGoal).wishes
        // The words stay until their goals are there, or the examples show between.
        withMotion(Motion.quick) {
            if let wishes { show(wishes) }
            isReading = false
        }
    }
}
