import SwiftUI

/// The year as twelve rings, the week strip's sibling: a month with a key
/// date has a ring that closes once that day's goal is done, this month is
/// bold, and a tap lights the month's squares on the board.
struct MonthStrip: View {
    let year: Int
    /// Goals with a day of their own.
    let dated: [BoardItem]
    let today: Date
    @Binding var month: Int?

    @Environment(\.glassAppearance) private var glassAppearance
    @Environment(\.appCanvas) private var canvas

    private let ringSize: CGFloat = 26

    var body: some View {
        let calendar = Calendar.current
        let now = calendar.component(.year, from: today) == year ? calendar.component(.month, from: today) : nil
        HStack(spacing: 0) {
            ForEach(1...12, id: \.self) { number in
                let goals = dated.filter { $0.date.map { calendar.component(.month, from: $0) } == number }
                cell(number, goals: goals, isNow: number == now)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func cell(_ number: Int, goals: [BoardItem], isNow: Bool) -> some View {
        let isPicked = month == number
        let done = goals.filter(\.isDone).count
        return Button {
            Haptics.selection()
            month = isPicked ? nil : number
        } label: {
            Text(Calendar.current.veryShortStandaloneMonthSymbols[number - 1])
                .font(.footnote.weight(isNow || isPicked || !goals.isEmpty ? .bold : .medium))
                .foregroundStyle(.white.opacity(isNow || isPicked ? 1 : goals.isEmpty ? 0.45 : 0.85))
                .frame(width: ringSize, height: ringSize)
                .background {
                    if isPicked { Circle().fill(.white.opacity(0.16)) }
                }
                .overlay {
                    if !goals.isEmpty {
                        ZStack {
                            Circle().stroke(.white.opacity(0.25), lineWidth: 2)
                            Circle()
                                .trim(from: 0, to: Double(done) / Double(goals.count))
                                .stroke(done == goals.count ? AppColors.success : canvas.look.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                    }
                }
                .overlay(alignment: .bottom) {
                    if isNow { Circle().fill(.white).frame(width: 4, height: 4).offset(y: 8) }
                }
                .frame(maxWidth: .infinity, minHeight: AppLayout.minHitTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .motion(AppMotion.snap, value: isPicked)
        .accessibilityLabel(spoken(number, goals: goals))
        .accessibilityAddTraits(isPicked ? [.isButton, .isSelected] : .isButton)
    }

    private func spoken(_ number: Int, goals: [BoardItem]) -> String {
        let name = Calendar.current.standaloneMonthSymbols[number - 1]
        return goals.isEmpty ? "\(name), no key dates" : "\(name), \(goals.map(\.title).joined(separator: ", "))"
    }
}
