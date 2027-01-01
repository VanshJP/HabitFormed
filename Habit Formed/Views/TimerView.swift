import SwiftData
import SwiftUI

/// The timer, full size. `TimerCenter` runs it, so it goes on with this closed.
struct TimerView: View {
    let habit: Habit

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(TimerCenter.self) private var center

    @State private var isResetting = false
    @State private var isStopping = false
    @State private var didFinish = false

    private var isOurs: Bool { center.habitID == habit.id }
    private var isDone: Bool { isOurs && center.hasFinished }

    var body: some View {
        NavigationStack {
            VStack(spacing: 36) {
                ring
                HStack(spacing: 12) {
                    Button("Reset") { isResetting = true }.buttonStyle(.bordered).disabled(!canReset)
                    Button(isDone ? "Done" : !isOurs ? "Start" : center.isRunning ? "Pause" : "Resume", action: press).buttonStyle(.borderedProminent)
                }
                .controlSize(.extraLarge)
                .buttonSizing(.flexible)
            }
            .padding(.horizontal, 32)
            .readableColumn()
            .navigationTitle(habit.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(role: .close) { dismiss() } }
                if isOurs, !isDone { ToolbarItem(placement: .topBarTrailing) { Button("Stop", role: .destructive) { isStopping = true } } }
            }
        }
        // Logs it once, when it gets to nothing.
        .task {
            while (try? await Task.sleep(for: .milliseconds(250))) != nil {
                guard isDone, !didFinish else { continue }
                didFinish = true
                Haptics.success()
                SoundEffects.logChime()
                center.finish(in: modelContext, habit: habit)
            }
        }
        .confirmationDialog("Start over?", isPresented: $isResetting, titleVisibility: .visible) {
            Button("Reset to \(habit.timerDurationSeconds / 60) min", role: .destructive) { center.reset() }
            Button("Keep going", role: .cancel) {}
        }
        .confirmationDialog("Stop the timer for \(habit.title)?", isPresented: $isStopping, titleVisibility: .visible) {
            Button("Stop", role: .destructive) { center.stop(); dismiss() }
            Button("Keep going", role: .cancel) {}
        } message: { Text("It won\u{2019}t be logged.") }
    }

    /// Drawn with the screen, so that starting and pausing never makes it jump.
    private var ring: some View {
        TimelineView(.animation(paused: !(isOurs && center.isRunning))) { context in
            let total = Double(isOurs ? center.totalSeconds : habit.timerDurationSeconds)
            let left = isOurs ? center.remainingInterval(at: context.date) : total
            ZStack {
                Circle().stroke(AppColors.track, lineWidth: 12)
                Circle()
                    .trim(from: 0, to: total > 0 ? min(max((total - left) / total, 0), 1) : 0)
                    .stroke(habit.color.glyphTone, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(Self.clock(left)).font(.system(size: 60, weight: .light)).monospacedDigit().minimumScaleFactor(0.5).lineLimit(1).padding(32)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(Int(left) / 60) minutes \(Int(left) % 60) seconds left")
        }
        .frame(maxWidth: 280, maxHeight: 280)
    }

    private var canReset: Bool { isOurs && Int(center.remainingInterval(at: Date()).rounded(.up)) < center.totalSeconds }

    private func press() {
        Haptics.medium()
        if isDone {
            center.finish(in: modelContext, habit: habit)
            dismiss()
        } else if !isOurs {
            center.start(habit: habit)
        } else if center.isRunning {
            center.pause()
        } else {
            center.resume(habit: habit)
        }
    }

    /// "24:59".
    static func clock(_ left: TimeInterval) -> String {
        let seconds = max(0, Int(left.rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
