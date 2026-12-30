import AppIntents
import SwiftUI
import WidgetKit

/// The widget at each size. Takes its family rather than reading it, so it can
/// be looked at anywhere.
struct TodayFace: View {
    var entry: TodayEntry
    var family: WidgetFamily

    var body: some View {
        switch family {
        case .accessoryInline: LockLine(entry: entry)
        case .accessoryRectangular: LockBlock(entry: entry)
        case .systemMedium: panel(2)
        default: panel(1)
        }
    }

    /// The next step on its instrument, or the next two.
    @ViewBuilder private func panel(_ count: Int) -> some View {
        if let word = entry.word {
            Rest(word: word, entry: entry, isWide: count > 1).transition(.identity)
        } else {
            let asks = Array(entry.next.prefix(count))
            HStack(spacing: 0) {
                ForEach(asks) { ask in
                    StepPanel(ask: ask, pressed: entry.pressed[ask.id]).frame(maxWidth: .infinity).transition(.identity)
                }
            }
            // Swapped at once, whole. The system would fade one picture into
            // the next and stretch it on the way, and a key is up or down.
            .id(asks.map(\.id))
            .transition(.identity)
            .animation(nil, value: asks.map(\.id))
        }
    }
}

/// One step and its instrument, all of it to press.
private struct StepPanel: View {
    var ask: Ask
    var pressed: Dial?

    @Environment(\.palette) private var palette

    var body: some View {
        if case .step(let leg) = ask.kind {
            // A toggle, not a button: it turns under the finger, before the
            // app has been woken to write it down.
            Toggle(isOn: ask.isDone, intent: CheckStepIntent(goal: ask.goalID, leg: leg.id, done: !ask.isDone)) { Text(ask.title) }
                .toggleStyle(PanelStyle(ask: ask, pressed: pressed))
        } else {
            // A number is set in the app.
            StepFace(title: ask.title, dial: ask.dial)
        }
    }
}

/// The key shows the press itself, so nothing fades under the finger.
private struct Steady: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

private struct PanelStyle: ToggleStyle {
    var ask: Ask
    var pressed: Dial?

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            StepFace(title: ask.title, dial: configuration.isOn == ask.isDone ? ask.dial : pressed ?? ask.dial)
                // Down, orange and counted in the same moment.
                .id(configuration.isOn)
                .transition(.identity)
                .animation(nil, value: configuration.isOn)
                .contentShape(.rect)
        }
        .buttonStyle(Steady())
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

private struct StepFace: View {
    var title: String
    var dial: Dial

    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            Text(title)
                .font(.faceFixed(15))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .frame(height: 38, alignment: .center)
                .padding(.horizontal, 12)
            FacePicture(instrument: dial.instrument).zIndex(-1)
            Text(dial.caption.isEmpty ? " " : dial.caption)
                .font(.faceFixed(12, .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .foregroundStyle(palette.quiet)
                .padding(.horizontal, 12)
        }
        .padding(.top, 10)
        .padding(.bottom, 12)
    }
}

/// Nothing more to press: a word, and the year.
private struct Rest: View {
    var word: String
    var entry: TodayEntry
    var isWide: Bool

    var body: some View {
        let layout = isWide ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
        layout {
            Text(word).font(.faceFixed(isWide ? 20 : 16)).frame(maxWidth: .infinity, alignment: .leading)
            if !entry.isEmpty { YearDots(year: entry.year, columns: isWide ? 25 : 23) }
        }
        .padding(isWide ? 20 : 15)
        .widgetAccentable()
    }
}

private struct LockBlock: View {
    var entry: TodayEntry

    var body: some View {
        if let word = entry.word {
            Label(word, systemImage: entry.isDone ? "checkmark.circle.fill" : "circle")
                .font(.faceFixed(16))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else if let ask = entry.next.first {
            HStack(spacing: 8) {
                mark(ask)
                VStack(alignment: .leading, spacing: 0) {
                    Text(ask.title).font(.faceFixed(15)).lineLimit(2).widgetAccentable()
                    Text(ask.dial.short).font(.faceFixed(12, .medium)).lineLimit(1).opacity(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    @ViewBuilder private func mark(_ ask: Ask) -> some View {
        if case .step(let leg) = ask.kind {
            Toggle(isOn: ask.isDone, intent: CheckStepIntent(goal: ask.goalID, leg: leg.id, done: !ask.isDone)) { Text(ask.title) }
                .toggleStyle(CircleStyle())
        }
    }
}

private struct CircleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Image(systemName: configuration.isOn ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 30))
            .contentShape(.rect)
            .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

private struct LockLine: View {
    var entry: TodayEntry

    var body: some View {
        Label(entry.word ?? entry.next.first?.title ?? "", systemImage: entry.isDone ? "checkmark" : "circle")
    }
}
