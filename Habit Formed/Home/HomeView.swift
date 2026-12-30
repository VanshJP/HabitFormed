import Combine
import SwiftData
import SwiftUI

/// Today's step on its instrument, the rest as rows, and orange when there is
/// nothing more to do.
struct HomeView: View {
    var goals: [Goal]

    @State private var home = HomeModel()
    @State private var now = Date.now
    @State private var path: [UUID] = []
    @State private var sheet: HomeSheet?
    @AppStorage(ListenIntent.requestKey, store: ListenIntent.defaults) private var isAskedToListen = false
    /// A goal asked for through Siri.
    @AppStorage(TellIntent.wishKey) private var wish = ""
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let climbs = goals.map(\.climb)
        let asks = climbs.asks(on: now)
        let rows = climbs.rows(on: now, giving: home.giving)
        let ask = rows.first { $0.id == home.focus } ?? asks.first { !$0.isDone } ?? rows.first

        NavigationStack(path: $path) {
            GeometryReader { proxy in
                let unit = min(proxy.size.width, Metrics.bench) / 4.02
                ZStack {
                    if let ask { page(ask, rows: rows, today: asks.count, unit: unit) }
                    finish(climbs, unit: unit, proxy: proxy)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    HomeFoot(home: home, listen: { home.listen(on: ask) }, add: { sheet = .new("") })
                        .panel(warm: isOrange)
                }
                .background { Palette.Ground() }
            }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                if let goal = goals.first(where: { $0.id == id }) { GoalView(goal: goal) }
            }
        }
        .panel()
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .new(let words): NewGoalView(words: words)
            case .number(let goal, let ask): NumberSheet(goal: goal) { value in
                guard let ask else { return }
                home.turn(ask, to: value)
                home.set(ask)
            }
            case .share: ShareView()
            }
        }
        .sheet(isPresented: $home.isTyping) {
            SaySheet(isRefused: home.ear.state == .denied) { home.read($0, on: ask) }
        }
        .onAppear {
            home.arrive(asks)
            openDemo()
        }
        .onChange(of: goals.map(\.id)) { old, new in
            if let id = new.last(where: { !old.contains($0) }) { home.welcome(id) }
        }
        .onChange(of: path) { home.leave(); home.look() }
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
            home.look()
            listenIfAsked()
            askIfWished()
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            now = .now
            home.isFinished = false
        }
    }

    private var isOrange: Bool { home.isFinished || home.reached != nil }

    // MARK: - The panel

    @ViewBuilder private func page(_ ask: Ask, rows: [Ask], today: Int, unit: CGFloat) -> some View {
        let panel = HomePanel(ask: ask, home: home, unit: unit, open: { path = [ask.goalID] }, type: { type(ask) })
        let list = HomeRows(rows: rows, today: today, current: ask.id, now: now, visit: home.visit, share: { sheet = .share })
        Group {
            if typeSize.isAccessibilitySize {
                // The instrument scrolls with the rows here, so a row brings it back.
                ScrollViewReader { reader in
                    ScrollView { VStack(spacing: 24) { panel.id("panel"); list } }
                        .onChange(of: ask.id) { withMotion(Motion.roll) { reader.scrollTo("panel", anchor: .top) } }
                }
            } else {
                VStack(spacing: 0) {
                    Spacer(minLength: 0).frame(maxHeight: 0.75 * unit)
                    panel
                    Spacer(minLength: 8).frame(maxHeight: 0.5 * unit)
                    HomeScroller { list }
                }
            }
        }
        .accessibilityHidden(isOrange)
    }

    private func type(_ ask: Ask) {
        guard let goal = goals.first(where: { $0.id == ask.goalID }) else { return }
        sheet = .number(goal, ask)
    }

    // MARK: - The orange

    @ViewBuilder private func finish(_ climbs: [Climb], unit: CGFloat, proxy: GeometryProxy) -> some View {
        let reached = climbs.first { $0.id == home.reached }
        let middle = CGPoint(x: proxy.size.width / 2, y: proxy.safeAreaInsets.top + 74 + 1.9 * unit)
        FinishView(
            title: reached == nil ? "Done for today" : "Done", wish: reached?.title,
            year: (reached.map { [$0] } ?? climbs).year(on: now), unit: unit,
            leave: "Your goals", isShown: isOrange, tap: leave
        )
        .background { Palette.warm.panel.ignoresSafeArea() }
        .panel(warm: true)
        .clipShape(Flood(share: isOrange ? 1.1 : 0, middle: middle).offset(y: -proxy.safeAreaInsets.top), style: .init())
        .ignoresSafeArea(edges: [])
        .allowsHitTesting(isOrange)
        .accessibilityHidden(!isOrange)
    }

    private func leave() {
        withMotion(Motion.flood) { home.reached = nil }
        home.leaveFinish()
    }

    // MARK: - From outside

    private func listenIfAsked() {
        guard isAskedToListen, phase == .active else { return }
        isAskedToListen = false
        home.listen(on: nil)
    }

    private func askIfWished() {
        guard !wish.isEmpty, phase == .active else { return }
        sheet = .new(wish)
        wish = ""
    }

    private func openDemo() {
        guard let screen = Demo.opens, let goal = goals[safe: Demo.goalIndex] else { return }
        switch screen {
        case "new": sheet = .new(Demo.words ?? "")
        case "share": sheet = .share
        case "goal": path = [goal.id]
        case "number": sheet = .number(goal, nil)
        case "focus": home.focus = goals.map(\.climb).rows(on: now).first { $0.goalID == goal.id }?.id
        case "reached": home.reached = goal.id
        default: break
        }
    }
}

private enum HomeSheet: Identifiable {
    case new(String), number(Goal, Ask?), share

    var id: String {
        switch self {
        case .new: "new"
        case .number(let goal, _): goal.id.uuidString
        case .share: "share"
        }
    }
}
