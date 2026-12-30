import AudioToolbox
import UIKit

/// What a finger feels, with the small sound that goes with it. The sounds
/// follow the silent switch.
enum Haptics {
    private static let select = UISelectionFeedbackGenerator()
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)

    /// Readies the motor as a finger comes down, so nothing arrives late.
    static func ready() {
        select.prepare()
        rigid.prepare()
        soft.prepare()
    }

    /// A choice changed, or a whole number going by on the scale.
    static func tick() {
        select.selectionChanged()
        Click.tick.play()
    }

    /// The finest line on the scale going by: felt, and hardly heard.
    static func graze() {
        select.selectionChanged()
        Click.graze.play()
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

    /// The same key coming up: lighter, as it is only a spring.
    static func lift() {
        soft.impactOccurred(intensity: 0.6)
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
