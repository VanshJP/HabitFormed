import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// A habit's timer, on the Lock Screen and in the Dynamic Island.
struct TimerActivity: Widget {
    typealias Context = ActivityViewContext<HabitTimerAttributes>

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HabitTimerAttributes.self) { context in
            HStack(spacing: 12) {
                name(context).font(.headline)
                Spacer(minLength: 8)
                TimeLeft(context: context).font(.title2)
                PauseButton(context: context)
            }
            .padding(16)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { name(context).font(.headline).padding(.leading, 6) }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(spacing: 10) {
                        TimeLeft(context: context).font(.title3)
                        PauseButton(context: context)
                    }
                }
            } compactLeading: {
                icon(context)
            } compactTrailing: {
                TimeLeft(context: context).frame(maxWidth: 52)
            } minimal: {
                icon(context)
            }
        }
    }

    private func icon(_ context: Context) -> some View {
        Image(systemName: context.attributes.habitSymbol).foregroundStyle(Color(hex: context.attributes.habitColorHex).mix(with: .white, by: 0.35))
    }

    private func name(_ context: Context) -> some View {
        Label { Text(context.attributes.habitTitle).lineLimit(1) } icon: { icon(context) }
    }
}

private struct TimeLeft: View {
    let context: TimerActivity.Context

    var body: some View {
        Group {
            if let end = context.state.endDate, end > .now, !context.state.isFinished {
                Text(timerInterval: .now...end, countsDown: true)
            } else if let left = context.state.pausedRemaining, !context.state.isFinished {
                let seconds = Int(left.rounded(.up))
                Text(String(format: "%d:%02d", seconds / 60, seconds % 60)).foregroundStyle(.secondary)
            } else {
                Text("Done")
            }
        }
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
    }
}

private struct PauseButton: View {
    let context: TimerActivity.Context

    var body: some View {
        if !context.state.isFinished {
            let isRunning = context.state.endDate != nil
            Button(intent: TimerControlIntent()) { Image(systemName: isRunning ? "pause.fill" : "play.fill") }
                .buttonBorderShape(.circle)
                .accessibilityLabel(isRunning ? "Pause" : "Resume")
        }
    }
}
