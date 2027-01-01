import Foundation

/// What a goal's number is dialed on: how much one mark of it is, and how many
/// marks there are.
nonisolated struct Ruler: Equatable, Sendable {
    let step: Double
    let marks: Int
    /// A mark with its number under it comes every so many.
    let labelled: Int

    /// `value` is about where the number is, which says how fine the marks can be.
    init(_ number: Climb.Number, near value: Double, isLift: Bool) {
        let size = max(value, number.isUnsaid ? number.target : 1)
        var step: Double = switch number.unit {
        case Climb.Number.time: number.target < 3_600 ? 5 : 30
        case "lb" where isLift: 5
        case "kg" where isLift: 2.5
        case _ where number.isFine: 0.1
        // By ones in the hundreds, by tens in the thousands.
        default: max(1, pow(10, (log10(max(size, 1) / 2)).rounded(.down) - 2))
        }
        let end = max(number.target, value) * 2
        while end / step > 20_000 { step *= 10 }
        self.step = step
        marks = max(Int((end / step).rounded(.up)), 40)
        labelled = number.isTime && step == 5 ? 12 : 10
    }

    func value(at mark: Int) -> Double { ((Double(min(max(mark, 0), marks)) * step) * 10).rounded() / 10 }

    /// Where a value is, in marks, and maybe between two of them.
    func place(of value: Double) -> Double { min(max(value / step, 0), Double(marks)) }
}
