import Foundation

/// The sums behind number goals.
nonisolated enum Camps {
    /// Rounds up to a figure a person would pick.
    static func natural(_ value: Double) -> Double {
        let step: Double = switch value {
        case ..<20: 1
        case ..<50: 5
        case ..<200: 10
        case ..<500: 25
        case ..<1_000: 50
        case ..<5_000: 100
        default: 500
        }
        return max(1, (value / step).rounded(.up) * step)
    }

    /// Where the number starts: what they said, unless it is already there.
    static func start(_ said: Double?, toward target: Double) -> Double {
        said.map { $0 < target ? $0 : 0 } ?? 0
    }

    /// Camps at quarters of the way, none twice and none already passed.
    static func quarters(from start: Double, to target: Double, round step: Double) -> [Double] {
        var gates: [Double] = []
        for quarter in 1...3 {
            let gate = ((start + (target - start) * Double(quarter) / 4) / step).rounded() * step
            let previous = gates.last ?? start
            if target > start ? gate > previous && gate < target : gate < previous && gate > target { gates.append(gate) }
        }
        return gates + [target]
    }

    /// Camps at each power of ten on the way, then the goal.
    static func tens(from start: Double, to target: Double) -> [Double] {
        let tens = [10, 100, 1_000, 10_000, 100_000, 1_000_000].map(Double.init).filter { $0 > start && $0 < target }
        return tens.suffix(5) + [target]
    }

    /// Which power of ten a camp climbs to: 10 is 0, 100 is 1.
    static func band(_ gate: Double) -> Int {
        [10, 100, 1_000, 10_000, 100_000].firstIndex { gate <= Double($0) } ?? 5
    }
}
