import SwiftUI

/// The rest of today, then every other goal, then the reminder.
struct HomeRows: View {
    var rows: [Ask]
    /// How many of the rows are today's.
    var today: Int
    var current: Ask.ID
    var now: Date
    var visit: (Ask) -> Void
    var share: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows.prefix(today).filter { $0.id != current }) { ask in
                HomeRow(ask: ask) { visit(ask) }
            }
            SendWeekRow(now: now, tap: share)
            let others = rows.dropFirst(today).filter { $0.id != current }
            if !others.isEmpty {
                ForEach(others) { ask in HomeRow(ask: ask) { visit(ask) }.opacity(0.72) }
                    .padding(.top, today > 1 ? 22 : 0)
            }
            ReminderLine().padding(.top, 10)
        }
        .padding(.horizontal, Metrics.margin)
        .frame(maxWidth: Metrics.column)
        .frame(maxWidth: .infinity)
        .motion(Motion.quick, value: current)
    }
}

/// Rows that fade out at both ends instead of being cut.
struct HomeScroller<Content: View>: View {
    @ViewBuilder var content: Content
    @State private var isScrolled = false

    var body: some View {
        ScrollView { content.padding(.bottom, 22) }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y > 2 } action: { _, new in isScrolled = new }
            .mask {
                VStack(spacing: 0) {
                    LinearGradient(colors: [.black.opacity(isScrolled ? 0 : 1), .black], startPoint: .top, endPoint: .bottom).frame(height: 24)
                    Color.black
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 30)
                }
                .motion(Motion.quick, value: isScrolled)
            }
    }
}
