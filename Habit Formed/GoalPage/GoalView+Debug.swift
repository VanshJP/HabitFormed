import SwiftUI

extension GoalView {
    /// For screenshots, with a demo year: `-state late`, `asleep` or `waits`,
    /// `-scroll plan`, `-sheet leg`, `add`, `day` or `rename`.
    func openDebug(_ scroller: ScrollViewProxy) {
        #if DEBUG
        guard Demo.isOn else { return }
        let calendar = Calendar.current
        let defaults = UserDefaults.standard
        switch defaults.string(forKey: "state") {
        case "late": goal.summitOn = calendar.date(byAdding: .day, value: 40, to: now) ?? now
        case "asleep": goal.startsOn = calendar.date(byAdding: .day, value: 3, to: now) ?? now
        case "waits":
            for leg in goal.climb.legs.dropLast() {
                for i in 0..<leg.times { goal.check(leg.id, on: calendar.date(byAdding: .day, value: -i - 1, to: now) ?? now) }
            }
        default: break
        }
        if let spot = defaults.string(forKey: "scroll") {
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                scroller.scrollTo(spot, anchor: .top)
            }
        }
        if let name = defaults.string(forKey: "sheet") {
            Task {
                try? await Task.sleep(for: .seconds(0.8))
                switch name {
                case "leg": if let leg = goal.climb.currentLeg { edit(leg) }
                case "add": add()
                case "day": sheet = .day
                case "rename": sheet = .rename
                default: break
                }
            }
        }
        #endif
    }
}
