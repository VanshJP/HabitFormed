import SwiftUI

/// Undo at the foot of a goal's page, where it was written. It takes no room
/// from the page, which keeps `room` at its end for it.
struct UndoFoot: ViewModifier {
    var home: HomeModel

    static let room = HomeFoot.line + 6

    /// Whether some of the page is under it.
    @State private var isOver = false

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) {
                $0.contentSize.height - ($0.visibleRect.maxY - $0.contentInsets.bottom) > Self.room - HomeFoot.line
            } action: { isOver = $1 }
            .overlay(alignment: .bottom) {
                if let what = home.undoes {
                    UndoLine(what: what, undo: home.undo)
                        .padding(.horizontal, Metrics.margin)
                        .frame(maxWidth: .infinity, minHeight: HomeFoot.line)
                        .background { FootGround(isEdged: isOver) }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
    }
}
