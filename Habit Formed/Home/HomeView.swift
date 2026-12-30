import Combine
import SwiftData
import SwiftUI

/// The day on one page, pressed where it is seen.
struct HomeView: View {
    var goals: [Goal]

    @State private var home = HomeModel()
    @State private var now = Date.now
    @State private var path: [UUID] = []
    @State private var sheet: HomeSheet?
    /// Some of the page is under the foot.
    @State private var runsOn = false
    @AppStorage(ListenIntent.requestKey, store: ListenIntent.defaults) private var isAskedToListen = false
    /// A goal asked for through Siri.
    @AppStorage(TellIntent.wishKey) private var wish = ""
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let climbs = goals.map(\.climb)

        NavigationStack(path: $path) {
            GeometryReader { proxy in
                ZStack {
                    page(climbs, screen: proxy.size)
                    finish(climbs, proxy: proxy)
                }
                .background { Palette.Ground() }
            }
            // Typing in a sheet over it moves nothing under it.
            .ignoresSafeArea(.keyboard)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                if let goal = goals.first(where: { $0.id == id }) { GoalView(goal: goal, home: home) }
            }
        }
        .panel()
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .new(let words): NewGoalView(words: words)
            case .number(let goal, let ask): NumberSheet(goal: goal) { home.give(ask, $0) }
            case .share(let goal): ShareView(goalID: goal)
            }
        }
        .sheet(isPresented: $home.isTyping) {
            SaySheet(isRefused: home.ear.state == .denied) { home.read($0) }
        }
        .onAppear(perform: openDemo)
        .onChange(of: goals.map(\.id)) { old, new in
            if let id = new.last(where: { !old.contains($0) }) { home.show(id) }
        }
        .onChange(of: home.wish) { _, wish in
            guard let wish else { return }
            sheet = .new(wish)
            home.wish = nil
        }
        .onChange(of: wish, initial: true) { askIfWished() }
        .onChange(of: isAskedToListen, initial: true) { listenIfAsked() }
        .onChange(of: phase) {
            guard phase == .active else { return }
            now = .now
            listenIfAsked()
            askIfWished()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in now = .now }
    }

    // MARK: - The page

    private func page(_ climbs: [Climb], screen: CGSize) -> some View {
        let board = climbs.board(on: now), room = CGSize(width: screen.width, height: screen.height - HomeFoot.height)
        return ScrollViewReader { reader in
            ScrollView {
                BoardList(board: board, year: climbs.year(on: now), home: home, screen: room, open: { path = [$0] }, type: type).padding(.bottom, 10)
            }
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: Bool.self) {
                $0.contentOffset.y + $0.containerSize.height - $0.contentInsets.bottom < $0.contentSize.height - 12
            } action: { runsOn = $1 }
            .onChange(of: home.spot) { _, spot in
                // A goal just made is not on the page yet.
                Task {
                    let waiting = goals.map(\.climb).board(on: now).waiting.first { $0.goalID == spot }
                    withMotion(Motion.roll) { reader.scrollTo(waiting?.id ?? BoardList.top, anchor: waiting == nil ? .top : .center) }
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) { TopFade() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HomeFoot(home: home, isEdged: runsOn, share: { sheet = .share(nil) }, add: { sheet = .new("") })
        }
        .accessibilityHidden(home.reached != nil)
    }

    /// The clock stays readable as the goals go by under it.
    private struct TopFade: View {
        @Environment(\.palette) private var palette
        var body: some View {
            Color.clear.frame(height: 8)
                .background {
                    LinearGradient(stops: [.init(color: palette.panel, location: 0.8), .init(color: palette.panel.opacity(0), location: 1)], startPoint: .top, endPoint: .bottom)
                        .ignoresSafeArea()
                }
                .allowsHitTesting(false)
        }
    }

    private func type(_ ask: Ask) {
        guard let goal = goals.first(where: { $0.id == ask.goalID }) else { return }
        sheet = .number(goal, ask)
    }

    // MARK: - A goal reached

    @ViewBuilder private func finish(_ climbs: [Climb], proxy: GeometryProxy) -> some View {
        let goal = climbs.first { $0.id == home.reached }
        FinishView(
            wish: goal?.title ?? "", year: (goal.map { [$0] } ?? climbs).year(on: now), unit: min(proxy.size.width, Metrics.bench) / 4.02,
            isShown: goal != nil, share: { sheet = .share(goal?.id) }, leave: { withMotion(Motion.finish) { home.reached = nil } }
        )
        .background { Palette.Ground() }
        .opacity(goal == nil ? 0 : 1)
        .allowsHitTesting(goal != nil)
        .accessibilityHidden(goal == nil)
    }

    // MARK: - From outside

    private func listenIfAsked() {
        guard isAskedToListen, phase == .active else { return }
        isAskedToListen = false
        home.listen()
    }

    private func askIfWished() {
        guard !wish.isEmpty, phase == .active else { return }
        sheet = .new(wish)
        wish = ""
    }

    private func openDemo() {
        guard let screen = Demo.opens else { return }
        if screen == "new" { return sheet = .new(Demo.words ?? "") }
        guard let goal = goals[safe: Demo.goalIndex] else { return }
        switch screen {
        case "share": sheet = .share(nil)
        case "goal": path = [goal.id]
        case "number": sheet = [goal.climb].board(on: now).rows.first?.asks.first(where: \.isNumber).map { .number(goal, $0) }
        case "reached": home.reached = goal.id
        default: break
        }
    }
}

private enum HomeSheet: Identifiable {
    case new(String), number(Goal, Ask), share(UUID?)

    var id: String {
        switch self {
        case .new: "new"
        case .number(let goal, _): goal.id.uuidString
        case .share: "share"
        }
    }
}
