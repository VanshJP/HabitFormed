import SwiftUI

/// Send it to someone, say it, new goal. Always there, within a thumb's reach.
struct HomeFoot: View {
    var home: HomeModel
    /// How much of the page is under it.
    var under: Under
    var share: () -> Void
    var add: () -> Void

    enum Under { case nothing, line, foot }

    /// As tall as Undo is, over the keys.
    static let line = Metrics.touch
    /// Left empty at the end of the page, so that a question covers nothing.
    static let room: CGFloat = 60
    private static let top: CGFloat = 13
    /// How far the keys reach into the empty space at the end of the screen.
    private static let low: CGFloat = 14

    var body: some View {
        HStack(spacing: 0) {
            RoundKey(name: "Share", symbol: "square.and.arrow.up", action: share).disabled(home.isListening)
            Spacer()
            microphone
            Spacer()
            RoundKey(name: "New goal", symbol: "plus", action: add).disabled(home.isListening)
        }
        .padding(.top, Self.top)
        .padding(.bottom, -Self.low)
        .padding(.horizontal, Metrics.margin)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .background { FootGround(isEdged: under == .foot && !home.isSaying) }
        .background(alignment: .top) { line }
        .motion(Motion.quick, value: home.isListening)
        .motion(Motion.quick, value: home.isSaying)
    }

    /// It comes up from behind the foot, and takes no room from the page.
    private var line: some View {
        let isUp = home.isSaying
        return HomeLine(home: home)
            .padding(.horizontal, Metrics.margin)
            .frame(maxWidth: Metrics.column, minHeight: Self.line)
            // As tall as its words, and not as the foot it stands on.
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .background { FootGround(isEdged: isUp && under != .nothing) }
            .geometryGroup()
            .alignmentGuide(.top) { $0[isUp ? .bottom : .top] }
    }

    /// Down for as long as it listens, and its mark moves with the voice.
    private var microphone: some View {
        RoundKey(
            name: home.isListening ? "Stop listening" : "Say what you did", symbol: home.isListening ? "waveform" : "mic.fill",
            level: home.isListening ? 0.2 + 0.8 * home.ear.level : 1, isDown: home.isListening, action: home.listen
        )
    }
}
