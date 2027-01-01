import SwiftUI

/// One habit on the Today grid: its name and a status line led by the
/// streak's number at the top, its glyph as a faint watermark running off
/// the top corner, and a bottom row that depends on how it is tracked.
/// Done (logged on the day shown) is the tile filled with the habit's
/// color, its marks turning white and the bottom row saying when it was
/// logged; a slide fills it from the knob as it moves.
/// - Manual: the slide-to-log track
/// - HealthKit: today's reading against the target, with a meter
/// - Timer: a play pill shaped like the slide
///
/// Gestures: tap opens the habit's page, the slide logs today, a long press
/// opens the context menu. On a past day every kind of habit gets the slide,
/// for that day, so a stray tap never logs one; taking one back is the
/// menu's "Remove this day's log".
struct HabitTileView: View {
    let habit: Habit
    /// The day the grid is showing. Equals today in normal use.
    var selectedDate: Date = .now
    /// True when the grid is showing a day before today.
    var isPastDay: Bool = false
    /// Logged on the day shown, the ledger's `.done`, handed down from the
    /// page's tracks so a tile never scans its logs: the fill, the white
    /// glyph, the featured tint and the spoken state all follow it, so a
    /// tile agrees with the week strip's ring and its own pill.
    /// A weekly habit's week is the status line's to say.
    let isDone: Bool
    let actions: HabitActions

    @Environment(HealthKitService.self) private var health
    @Environment(TimerCenter.self) private var timerCenter
    @Environment(DayTracker.self) private var dayTracker

    /// How far the first coat has poured, 0...1. The knob drives it while it
    /// slides; a log or an undo made anywhere else plays it to 1 or 0.
    @State private var fill: CGFloat = 0
    /// The second coat, the color itself, poured once the log lands.
    @State private var coat: CGFloat = 0
    /// While the knob is held the long-press menu stays empty, so pausing
    /// mid-slide never opens it.
    @State private var isSliding = false
    @State private var showStopConfirm = false

    private let padding = AppLayout.padding

    var body: some View {
        // Re-render at midnight so today-driven state updates.
        let _ = dayTracker.today

        return content
            .frame(maxWidth: .infinity, minHeight: 126, alignment: .topLeading)
            .background { watermark }
            // A resting interval habit recedes so it reads as "sitting out
            // today" yet stays discoverable.
            .opacity(intervalRestingDays == nil || isPastDay ? 1 : 0.6)
            .completionFill(habit.color, amount: $fill, coat: coat)
            .card()
            .contentShape(.rect(cornerRadius: AppLayout.radius))
            .onTapGesture { Haptics.light(); actions.open() }
            .contextMenu {
                if !isSliding {
                    HabitContextMenu(habit: habit, selectedDate: selectedDate, isPastDay: isPastDay, actions: actions, timerCenter: timerCenter)
                }
            }
            .confirmationDialog(
                "Stop the timer for \(habit.title)?",
                isPresented: $showStopConfirm,
                titleVisibility: .visible
            ) {
                Button("Stop", role: .destructive) {
                    Haptics.warning()
                    timerCenter.stop()
                }
                Button("Keep going", role: .cancel) {}
            } message: {
                Text("This session won't be logged.")
            }
            .onAppear { syncFill(fillState, animation: nil) }
            .onChange(of: fillState) { old, new in
                // A log or an undo plays; moving to another day just shows it.
                syncFill(new, animation: old.day == new.day ? AppMotion.settle : nil)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint("Opens history. Long press for options.")
    }

    // MARK: - Layout

    /// The name and the status line at the top, the way to log at the
    /// bottom, and the watermark showing through between them.
    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(habit.title)
                .font(.headline)
                .foregroundStyle(isDone ? .white : .primary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)
            HabitStatusLine(habit: habit, selectedDate: selectedDate, isPastDay: isPastDay, isOnFill: isDone, prominent: true)
            Spacer(minLength: 12)
            bottomSection
        }
        .padding(padding)
    }

    /// The glyph huge and faint, running off the top trailing corner
    /// behind everything: the tile's art, there without asking to be read,
    /// and clear of the way to log along the bottom. White on the fill.
    private var watermark: some View {
        Image(systemName: habit.symbol)
            .font(.system(size: 84, weight: .medium))
            .foregroundStyle(isDone ? Color.white.opacity(0.14) : habit.color.glyphTone.opacity(0.14))
            .offset(x: 20, y: -16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
            .clipShape(.rect(cornerRadius: AppLayout.radius))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// "Logged 9:41 AM" or "Run, 32m", where a done tile's way to log was.
    private var loggedLabel: String? {
        habit.todayCompletion.map { $0.workoutText ?? "Logged \($0.loggedAt.formatted(date: .omitted, time: .shortened))" }
    }

    // MARK: - Fill

    private var fillState: CompletionFill.Key {
        CompletionFill.Key(day: selectedDate.startOfDay, done: isDone)
    }

    private func syncFill(_ state: CompletionFill.Key, animation: Animation?) {
        CompletionFill.sync(state, fill: $fill, coat: $coat, animation: animation)
    }

    // MARK: - Bottom section

    @ViewBuilder
    private var bottomSection: some View {
        if isPastDay {
            SlideToLogTrack(accent: habit.color, isLogged: isDone, progress: $fill, isSliding: $isSliding, loggedLabel: habit.completion(on: selectedDate)?.workoutText ?? "Logged") {
                actions.togglePastDay()
            }
        } else {
            switch habit.trackKind {
            case .health: healthProgressView
            // Done, every tile says so in the same way.
            case .timer: if isDone { manualSlide } else { timerRow }
            case .manual, .workout: manualSlide
            }
        }
    }

    /// Today's HealthKit reading against the target; weekly habits show the
    /// week-to-date sum.
    private var healthProgressView: some View {
        let isWeekly = habit.frequency == .weekly
        let liveValue = (isWeekly
            ? health.liveWeeklyValues[habit.source.rawValue]
            : health.liveValues[habit.source.rawValue]) ?? 0
        let progress = min(liveValue / max(habit.targetValue, 1), 1.0)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(habit.source.compactValue(liveValue))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText(value: liveValue))
                    .motion(AppMotion.snap, value: liveValue)
                Text("of \(habit.source.compactValue(habit.targetValue))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if isWeekly { Text("this week").font(.caption).foregroundStyle(.secondary) }
            }
            MeterBar(fraction: progress, color: isDone ? .white : habit.color.glyphTone, track: isDone ? .white.opacity(0.3) : AppColors.track)
                .motion(AppMotion.settle, value: progress)
        }
        .foregroundStyle(isDone ? .white : .primary)
        .frame(minHeight: SlideToLogTrack.trackHeight, alignment: .bottom)
    }

    /// Shaped like the slide it stands in for, so every tile's bottom row
    /// is one pill: the play glyph on a disc where the knob would sit, the
    /// length beside it. Tap anywhere on it to start.
    private var timerRow: some View {
        Button {
            Haptics.medium()
            actions.startTimer()
        } label: {
            HStack(spacing: 0) {
                Image(systemName: timerIcon)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .symbolEffect(.variableColor.iterative, isActive: timerIsActiveForThisHabit && timerCenter.isRunning)
                    .symbolSwap(timerIcon)
                    .frame(width: SlideToLogTrack.knobSize, height: SlideToLogTrack.knobSize)
                    .background(Circle().fill(habit.color).opacity(isDone ? 0 : 1))
                Text(timerLabel)
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(isDone ? AnyShapeStyle(.white.opacity(0.85)) : AnyShapeStyle(.secondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .padding(.trailing, SlideToLogTrack.knobSize * 0.3)
            }
            .padding(.horizontal, SlideToLogTrack.inset)
            .frame(maxWidth: .infinity, minHeight: SlideToLogTrack.trackHeight)
            .background(Capsule().fill(isDone ? .clear : AppColors.track))
            .contentShape(Capsule())
        }
        .buttonStyle(PressStyle())
        .disabled(habit.isCompletedToday)
        .accessibilityLabel(timerIsActiveForThisHabit ? "Open timer" : "Start \(habit.timerDurationSeconds / 60) minute timer")
        // Inside-out gesture priority: this absorbs the long press before
        // the tile's context menu can claim it.
        .onLongPressGesture(minimumDuration: 0.6) {
            guard timerIsActiveForThisHabit else { return }
            Haptics.light()
            showStopConfirm = true
        }
    }

    private var timerIsActiveForThisHabit: Bool { timerCenter.habitID == habit.id }

    private var timerIcon: String {
        if habit.isCompletedToday { return "checkmark" }
        if !timerIsActiveForThisHabit { return "play.fill" }
        return timerCenter.isRunning ? "waveform" : "pause.fill"
    }

    private var timerLabel: String {
        if habit.isCompletedToday { return loggedLabel ?? "Done" }
        if timerIsActiveForThisHabit {
            let s = timerCenter.remainingSeconds
            return String(format: "%d:%02d", s / 60, s % 60)
        }
        return "\(habit.timerDurationSeconds / 60) min"
    }

    /// Manual: the slide track, swapped for a resting pill while an interval
    /// countdown runs so an early cycle does not invite a log.
    @ViewBuilder
    private var manualSlide: some View {
        if let remaining = intervalRestingDays {
            intervalRestingPill(days: remaining)
        } else {
            SlideToLogTrack(accent: habit.color, isLogged: isDone, progress: $fill, isSliding: $isSliding,
                            label: habit.trackKind == .workout ? "Work out or slide" : "Slide to log", loggedLabel: loggedLabel) {
                actions.log()
            }
        }
    }

    /// Days left on an interval countdown while the tile stays log-free; nil
    /// whenever the slide track belongs.
    private var intervalRestingDays: Int? { habit.restingDaysLeft }

    private func intervalRestingPill(days: Int) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "clock")
                .font(.footnote.weight(.semibold))
            Text(days == 1 ? "Next log tomorrow" : "Next log in \(days) days")
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, minHeight: SlideToLogTrack.trackHeight)
        .background(Capsule().fill(AppColors.track))
    }

    // MARK: - Accessibility

    private var accessibilityLabel: String {
        let state = isDone ? "done" : "not done"
        return "\(habit.title), \(state), \(habit.displayStreak) \(habit.streakUnitLabel) streak"
    }
}
