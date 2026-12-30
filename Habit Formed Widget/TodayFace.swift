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
        case .systemLarge: Whole(entry: entry)
        case .systemMedium: panel(2)
        default: panel(1)
        }
    }

    /// The next step on its key, or the next two.
    @ViewBuilder private func panel(_ count: Int) -> some View {
        if let word = entry.word {
            Rest(word: word, entry: entry, isWide: count > 1).transition(.identity)
        } else {
            let asks = Array(entry.next.prefix(count))
            Keys(asks: asks)
                .padding(11)
                // Swapped at once, whole. The system would fade one picture into
                // the next and stretch it on the way, and a key is up or down.
                .id(asks.map(\.id))
                .transition(.identity)
                .animation(nil, value: asks.map(\.id))
        }
    }
}

/// All of the day, as it is at Home: a key stays where it is once it is down.
private struct Whole: View {
    var entry: TodayEntry

    @Environment(\.palette) private var palette

    var body: some View {
        if entry.asks.isEmpty {
            Rest(word: entry.word ?? "", entry: entry, isWide: false)
        } else {
            let keys = entry.keys, isShort = keys.count < 4
            VStack(spacing: 6) {
                if isShort {
                    let drums = Drums(Double(entry.year.total)).since(Drums(Double(entry.year.total - entry.year.added)))
                    WidgetPicture(name: "\(entry.year.total)|\(entry.year.added)") { space in WheelFace(drums: drums, unit: min(space.height / 1.6, space.width / 4)) }
                        .id(entry.year.total).transition(.identity)
                    Text(entry.year.words).font(.faceFixed(13, .medium)).foregroundStyle(palette.quiet).padding(.bottom, 6)
                }
                Keys(asks: keys).frame(height: isShort ? CGFloat(keys.count) * 78 - 6 : nil)
            }
            .padding(12)
        }
    }
}

private struct Keys: View {
    var asks: [Ask]

    var body: some View {
        VStack(spacing: 6) { ForEach(asks) { WidgetKey(ask: $0) } }
    }
}

/// A toggle, not a button: it turns under the finger, before the app has been
/// woken to write it down.
private struct StepToggle: View {
    var ask: Ask
    var leg: UUID

    var body: some View {
        if #available(iOS 27, *) {
            Toggle(isOn: ask.isDone, intent: PressStepIntent(goal: ask.goalID, leg: leg, done: !ask.isDone)) { Text(ask.title) }
        } else {
            Toggle(isOn: ask.isDone, intent: CheckStepIntent(goal: ask.goalID, leg: leg, done: !ask.isDone)) { Text(ask.title) }
        }
    }
}

/// One step, all of it to press.
private struct WidgetKey: View {
    var ask: Ask

    var body: some View {
        if case .step(let leg) = ask.kind {
            StepToggle(ask: ask, leg: leg.id).toggleStyle(KeyStyle(ask: ask))
        } else {
            // A number is given in the app.
            KeyPicture(ask: ask, isDown: ask.isDone).accessibilityElement().accessibilityLabel(ask.prompt)
        }
    }
}

/// The key shows the press itself, so nothing fades under the finger.
private struct Steady: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

private struct KeyStyle: ToggleStyle {
    var ask: Ask

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            KeyPicture(ask: ask, isDown: configuration.isOn)
                .id(configuration.isOn)
                .transition(.identity)
                .animation(nil, value: configuration.isOn)
                .contentShape(.rect)
        }
        .buttonStyle(Steady())
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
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
            StepToggle(ask: ask, leg: leg.id).toggleStyle(CircleStyle())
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
