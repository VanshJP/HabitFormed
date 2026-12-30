import SwiftUI

/// How many times, said the way people think of it: "12 times, 4 weeks".
struct TimesStepper: View {
    @Binding var times: Int
    var perWeek: Int
    var everyDays = 0

    private var words: String {
        let weeks = Int(Climb.Leg.weeks(times: times, perWeek: max(perWeek, 1), everyDays: everyDays).rounded(.up))
        return "\(times) \(times == 1 ? "time" : "times"), \(weeks) \(weeks == 1 ? "week" : "weeks")"
    }

    var body: some View {
        HStack(spacing: 8) {
            button("minus", by: -1)
            Text(words)
                .font(.face(.step))
                .multilineTextAlignment(.center)
                .contentTransition(.numericText())
                .frame(maxWidth: .infinity)
            button("plus", by: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("How many times")
        .accessibilityValue(words)
        .accessibilityAdjustableAction { direction in
            change(by: direction == .increment ? 1 : -1)
        }
    }

    private func button(_ symbol: String, by amount: Int) -> some View {
        Button { change(by: amount) } label: {
            Image(systemName: symbol)
                .font(.title3.weight(.bold))
                .frame(width: 52, height: 52)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .buttonRepeatBehavior(.enabled)
        .disabled(times + amount < 1)
        .opacity(times + amount < 1 ? 0.3 : 1)
    }

    private func change(by amount: Int) {
        guard times + amount >= 1, times + amount <= 999 else { return }
        withMotion(Motion.quick) { times += amount }
        Haptics.tick()
    }
}
