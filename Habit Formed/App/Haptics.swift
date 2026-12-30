import AudioToolbox
import UIKit

/// What a finger feels, with the small sound that goes with it. The sounds
/// follow the silent switch.
enum Haptics {
    private static let select = UISelectionFeedbackGenerator()
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)

    /// Readies the motor as a finger comes down, so nothing arrives late.
    static func ready() {
        select.prepare()
        rigid.prepare()
        soft.prepare()
        heavy.prepare()
    }

    /// A choice changed.
    static func tick() {
        select.selectionChanged()
        Click.tick.play()
    }

    /// The scale dropping into its next line, stiff and short. A whole number
    /// is a deeper one.
    static func seat(isWhole: Bool) {
        heavy.impactOccurred(intensity: isWhole ? 1 : 0.5)
        (isWhole ? Click.tick : .graze).play()
    }

    /// A drum falling into its next digit.
    static func notch() {
        rigid.impactOccurred(intensity: 0.55)
        Click.tick.play()
    }

    /// The drums coming to rest.
    static func land() {
        rigid.impactOccurred(intensity: 0.8)
        Click.land.play()
    }

    /// A key bottoming out.
    static func press() {
        rigid.impactOccurred(intensity: 1)
        Click.press.play()
    }

    /// The same key as it is let go, and stays: the catch taking hold.
    static func latch() { rigid.impactOccurred(intensity: 0.4) }

    /// A key that is down, pushed past its catch.
    static func unlatch() {
        rigid.impactOccurred(intensity: 0.75)
        Click.tick.play()
    }

    /// And coming up: lighter, as it is only a spring.
    static func lift() {
        soft.impactOccurred(intensity: 0.8)
        Click.lift.play()
    }

    /// Nothing more to count today.
    static func refuse() { rigid.impactOccurred(intensity: 0.35) }

    /// The day done, a goal begun, a goal reached.
    static func arrive() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        Click.done.play()
    }
}

/// The app's six sounds, made by `Tools/Sound`.
private enum Click: String {
    case tick, graze, land, press, lift, done

    private static var loaded: [Click: SystemSoundID] = [:]

    /// A simulator would play them through the Mac, so it is silent. Launch
    /// with `-sound 1` to hear them there.
    private static let isSilent: Bool = {
        #if targetEnvironment(simulator)
        !UserDefaults.standard.bool(forKey: "sound")
        #else
        false
        #endif
    }()

    func play() {
        guard !Self.isSilent else { return }
        if Self.loaded[self] == nil, let url = Bundle.main.url(forResource: rawValue, withExtension: "caf") {
            var id: SystemSoundID = 0
            AudioServicesCreateSystemSoundID(url as CFURL, &id)
            Self.loaded[self] = id
        }
        if let id = Self.loaded[self] { AudioServicesPlaySystemSound(id) }
    }
}
