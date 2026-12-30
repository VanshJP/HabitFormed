import QuartzCore
import UIKit

/// Turns the drums. They have weight: they follow a finger, roll to where they
/// were let go, and land, ticking as each notch passes. A drum the number no
/// longer needs leaves once it has landed.
@Observable
final class Roller {
    private(set) var drums: Drums

    @ObservationIgnored private var aim: Drums
    /// What it is once there, with no blank drum before it.
    @ObservationIgnored private var goal: Drums
    @ObservationIgnored private var speeds: [Double]
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var ticks = true

    init(_ drums: Drums = Drums(0)) {
        self.drums = drums
        (aim, goal) = (drums, drums)
        speeds = Array(repeating: 0, count: drums.count)
    }

    var isRolling: Bool { link != nil }

    /// Under a finger.
    func hold(_ next: Drums) {
        stop()
        let next = next.isLike(drums) ? next.nearest(to: drums) : next
        if next.isLike(drums), notch(next) != notch(drums) { Haptics.notch() }
        (drums, aim) = (next, next)
    }

    /// There at once, without a sound: another goal's number, seen for the
    /// first time.
    func set(_ next: Drums) {
        stop()
        (drums, aim) = (next, next)
    }

    /// To another goal's number.
    func go(to next: Drums) { next.count == drums.count ? roll(to: next, isQuiet: true) : set(next) }

    func roll(to next: Drums, isQuiet: Bool = false) {
        let count = max(next.count, drums.count), wide = next.padded(to: count), now = drums.padded(to: count)
        guard wide.isLike(now), !UIAccessibility.isReduceMotionEnabled else { return set(next) }
        aim = wide.nearest(to: now)
        goal = next
        guard zip(aim.turns, now.turns).contains(where: { abs($0 - $1) > 0.000_1 }) else { return set(next) }
        // The colour it will have, so it is orange as it comes.
        drums = now
        for i in aim.drums.indices { drums.drums[i].plain = aim.drums[i].plain }
        // A long way round ticks only as it lands.
        ticks = !isQuiet && zip(aim.turns, drums.turns).allSatisfy { abs($0 - $1) < 2.5 }
        if speeds.count != drums.count { speeds = Array(repeating: 0, count: drums.count) }
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.preferredFrameRateRange = .init(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    @objc private func step(_ link: CADisplayLink) {
        // A slow frame is taken in short strides, so the spring stays true.
        let time = min(link.targetTimestamp - link.timestamp, 1.0 / 20), strides = max(1, Int((time * 240).rounded(.up)))
        var next = drums, turns = drums.turns
        for _ in 0..<strides {
            for i in turns.indices {
                speeds[i] += ((aim.turns[i] - turns[i]) * 260 - speeds[i] * 30) * time / Double(strides)
                turns[i] += speeds[i] * time / Double(strides)
            }
        }
        next.turns = turns
        if ticks, notch(next) != notch(drums) { Haptics.notch() }
        if zip(aim.turns, turns).allSatisfy({ abs($0 - $1) < 0.004 }), speeds.allSatisfy({ abs($0) < 0.05 }) {
            drums = goal
            stop()
            Haptics.land()
        } else {
            drums = next
        }
    }

    private func stop() {
        link?.invalidate()
        link = nil
        speeds = Array(repeating: 0, count: drums.count)
    }

    private func notch(_ drums: Drums) -> [Int] { drums.turns.map { Int($0.rounded()) } }
}
