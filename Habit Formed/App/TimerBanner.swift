import SwiftUI

/// The running timer, over every page. A tap opens it.
struct TimerBanner: View {
    @Environment(TimerCenter.self) private var timer
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            TimelineView(.periodic(from: .now, by: 0.5)) { context in
                let left = timer.remainingInterval(at: context.date)
                let isOver = timer.endDate != nil && left <= 0
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(AppColors.track, lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: timer.progress(at: context.date))
                            .stroke(timer.habitColor.glyphTone, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: isOver ? "checkmark" : timer.isRunning ? "timer" : "pause.fill").font(.caption.weight(.semibold))
                    }
                    .frame(width: 30, height: 30)
                    Text(timer.habitTitle).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Spacer()
                    Text(isOver ? "Done" : TimerView.clock(left)).font(.body.monospacedDigit())
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .contentShape(.rect)
            }
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .accessibilityLabel("\(timer.habitTitle) timer")
    }
}
