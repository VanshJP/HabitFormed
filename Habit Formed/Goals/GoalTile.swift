import SwiftUI

/// One goal, small: its name, where it stands, and a round button for the one thing
/// to do about it. Anywhere else on it opens its page.
struct GoalTile: View {
    var face: GoalFace
    var open: () -> Void
    var act: () -> Void

    private var isOnce: Bool { face.shelf == .once }

    var body: some View {
        HStack(alignment: isOnce ? .center : .top, spacing: 0) {
            if isOnce { button }
            Button(action: open) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(face.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                        .foregroundStyle(face.isDone && isOnce ? .secondary : .primary)
                    if !face.line.isEmpty {
                        Text(face.line).font(.footnote).foregroundStyle(.secondary).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                            .contentTransition(.numericText())
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: isOnce ? .leading : .topLeading)
                .padding(.top, isOnce ? 8 : 12)
                .padding(.bottom, isOnce ? 8 : 22)
                .padding(.leading, isOnce ? 0 : AppLayout.padding)
                .padding(.trailing, isOnce ? 10 : 0)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            if !isOnce, face.act != .none { button }
        }
        .frame(minHeight: isOnce ? 54 : 78)
        .overlay(alignment: .bottom) {
            if !isOnce { MeterBar(fraction: face.share, height: 4).padding(.horizontal, AppLayout.padding).padding(.bottom, 10) }
        }
        .card()
        .contentShape(.contextMenuPreview, .rect(cornerRadius: AppLayout.radius, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private var button: some View {
        Button(action: act) {
            Image(systemName: symbol)
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(isFilled ? AnyShapeStyle(.tint) : face.act == .number || isAdd ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: AppLayout.minHitTarget, height: AppLayout.minHitTarget)
                .contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }

    private var isAdd: Bool { if case .add = face.act { true } else { false } }

    private var isFilled: Bool {
        switch face.act {
        case .today(_, let isDone): isDone
        case .once: face.isDone
        default: false
        }
    }

    private var symbol: String {
        switch face.act {
        case .add: "plus.circle.fill"
        case .number: "plusminus.circle.fill"
        case .today, .once: isFilled ? "checkmark.circle.fill" : "circle"
        case .none: "circle"
        }
    }

    private var label: String {
        switch face.act {
        case .add(let leg): "\(leg.title), add one"
        case .number: "Set \(face.title)"
        case .today: "\(face.title), \(isFilled ? "done today" : "mark today done")"
        case .once, .none: "\(face.title), \(isFilled ? "done" : "mark as done")"
        }
    }
}

/// What Apple Health keeps by itself: only read, never pressed.
struct HealthReadingsCard: View {
    var faces: [GoalFace]
    var open: (UUID) -> Void

    @AppStorage(Setting.healthNumbersIsOn) private var isOn = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        VStack(alignment: .leading, spacing: 12) {
            layout {
                ForEach(faces) { face in
                    Button { open(face.id) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(face.title).font(.footnote).foregroundStyle(.secondary)
                            Text(face.now.isEmpty ? "None yet" : face.now)
                                .font(face.now.isEmpty ? .subheadline : .title3.weight(.semibold))
                                .foregroundStyle(face.now.isEmpty ? .secondary : .primary)
                            Text(face.isDone ? "reached" : face.aim).font(.footnote).foregroundStyle(.secondary)
                        }
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                }
            }
            if !isOn, HealthWatch.isAvailable {
                Button("Connect Apple Health") { Task { await HealthWatch.allow() } }.font(.subheadline.weight(.medium))
            }
        }
        .padding(AppLayout.padding)
        .card()
    }
}
