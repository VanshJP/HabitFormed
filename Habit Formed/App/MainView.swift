import SwiftData
import SwiftUI

/// The app's two pages, one over the other: the day's habits, and a swipe up from
/// them the goals. What you can say is at the foot of both.
struct MainView: View {
    var openReport: (Date, ReportScope) -> Void

    @Environment(Notices.self) private var notices
    @Environment(VoiceLogger.self) private var logger
    @Environment(HealthKitService.self) private var health
    @Environment(\.modelContext) private var modelContext

    @State private var page = Page.today
    @State private var position = ScrollPosition(edge: .top)
    /// What can be seen of a page between the bars.
    @State private var viewport: CGFloat = 0
    @State private var lift = Lift()
    @AppStorage(AppPreferences.backdrop) private var backdrop = Backdrop.standard
    /// How tall Today is, which is where the goals begin.
    @State private var todayHeight: CGFloat = 0

    enum Page { case today, goals }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                TodayView(isShown: page == .today, openReport: openReport)
                    .frame(minHeight: viewport, alignment: .top)
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { todayHeight = $0 }
                    // Gone by the time it is under the bar over the goals.
                    .visualEffect { today, place in
                        today.opacity(min(max(place.frame(in: .scrollView).maxY / 90, 0), 1))
                    }
                // Once the day is as tall as the screen, or they would be on it.
                if viewport > 0 {
                    GoalsView()
                        .modelContainer(Store.container)
                        .frame(minHeight: viewport, alignment: .top)
                        // Further back than it came, or a bar that changes with the page could turn
                        // it back and forth for ever.
                        .onGeometryChange(for: Bool.self) { [reach = viewport * (page == .goals ? 0.7 : 0.4)] in $0.frame(in: .scrollView).minY < reach } action: { page = $0 ? .goals : .today }
                        // Not there yet, under the bar over the day.
                        .visualEffect { [viewport] goals, place in
                            goals.opacity(min(max((viewport - place.frame(in: .scrollView).minY) / 90, 0), 1))
                        }
                }
            }
            .padding(.horizontal, AppLayout.margin)
            .readableColumn()
        }
        .scrollPosition($position)
        .scrollTargetBehavior(TwoPages(edge: todayHeight, viewport: viewport))
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: CGFloat.self, of: \.containerSize.height) { _, height in
            // The bar grows while it listens or asks, and no page moves for that.
            if !logger.isBusy, logger.guess == nil { viewport = height }
        }
        .refreshable {
            await health.syncHealthKitHabits(in: modelContext)
            HealthWatch.sync()
        }
        .onScrollGeometryChange(for: CGFloat.self) { [todayHeight] in min(max(($0.contentOffset.y + $0.contentInsets.top) / max(todayHeight, 1), 0), 1) } action: { lift.share = $1 }
        .background { BackdropView(backdrop: backdrop, lift: lift) }
        .environment(\.backdrop, backdrop)
        .toolbarTitleDisplayMode(.inline)
        // It has nothing in it over the goals, and would go and take its height with it.
        .toolbarVisibility(.visible, for: .navigationBar)
        .scrollEdgeEffectStyle(backdrop == .plain ? .hard : .soft, for: .bottom)
        // Left to itself it turns hard on the way back from the goals, and cuts the drawing.
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollIndicators(.hidden)
        .safeAreaBar(edge: .bottom) {
            MainBar(page: page, turn: turn)
                .padding(.horizontal, AppLayout.margin)
                .padding(.bottom, 4)
                .readableColumn()
        }
        .overlay(alignment: .top) { notice }
        // A number is typed in front of the page, which stays as it is.
        .ignoresSafeArea(.keyboard)
        .voiceSheets()
        .onAppear(perform: openDemo)
    }

    private func turn() {
        Haptics.light()
        withMotion(AppMotion.settle) { position.scrollTo(y: page == .today ? todayHeight : 0) }
    }

    @ViewBuilder private var notice: some View {
        if let notice = notices.current {
            NoticeView(notice: notice, undo: notices.undo) { notices.clear(notice.id) }
                .padding(.horizontal, AppLayout.margin)
                .padding(.top, 4)
                .readableColumn()
                .id(notice.id)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func openDemo() {
        switch Demo.opens {
        case "goals":
            Task {
                try? await Task.sleep(for: .seconds(0.6))
                turn()
            }
        case "listen": logger.listen(notices)
        case "report": openReport(.now, .day)
        case "week": openReport(.now, .week)
        case "year": openReport(.now, .year)
        default: break
        }
    }
}

/// Rests on one page or the other, and never between them. A throw that began
/// further off ends where its own page does, and the next one turns to the other.
struct TwoPages: ScrollTargetBehavior {
    /// Where the second begins.
    var edge: CGFloat
    var viewport: CGFloat
    /// A page this little way down is still at its top.
    private static let near: CGFloat = 40

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.y = Self.rest(target.rect.minY, from: context.originalTarget.rect.minY, speed: context.velocity.dy, edge: edge, viewport: viewport)
    }

    static func rest(_ y: CGFloat, from start: CGFloat, speed: CGFloat, edge: CGFloat, viewport: CGFloat) -> CGFloat {
        guard edge > 0, viewport > 0 else { return y }
        // The last of the first page that can be seen by itself.
        let end = max(edge - viewport, 0), isThrown = speed != 0, enough = viewport / 6
        if start >= edge - 1 {
            if y >= edge || (y <= end && !isThrown) { return y }
            if isThrown { return start > edge + Self.near ? edge : end }
            return edge - y > enough ? end : edge
        }
        if y <= end || (y >= edge && !isThrown) { return y }
        if isThrown { return start < end - Self.near ? end : edge }
        return y - end > enough ? edge : end
    }
}
