import SwiftData
import SwiftUI

/// The year, the app's other page: twelve months, the board of everything
/// you are doing this year, and under it the next key date with how the
/// squares behind it stand. Tap a square to log it.
struct YearPage: View {
    @Environment(DayTracker.self) private var dayTracker

    let goals: [YearGoal]
    let habits: [Habit]
    @Binding var year: Int
    @Binding var month: Int?
    /// Off while Today is showing, when the board waits large behind it.
    let isShown: Bool
    let onAdd: () -> Void
    let onOpenHabit: (Habit) -> Void

    @State private var openGoal: YearGoal?
    @State private var celebration = 0

    var body: some View {
        let today = dayTracker.today
        let items = BoardBuilder.items(year: year, goals: goals, habits: habits, today: today)
        let done = Set(items.filter(\.isDone).map(\.id))
        let shape = BoardShape(count: items.count)
        let lines = shape.lines { done.contains(items[$0].id) }
        let near = lines.near.flatMap { shape.places[$0.missing] }.map { items[$0] }
        let focus = YearFocus.make(items: items, month: month, today: today)

        PageScrollView {
            VStack(alignment: .leading, spacing: AppLayout.chapterSpacing) {
                VStack(alignment: .leading, spacing: 16) {
                    PageTopRow(onAdd: onAdd) { title }
                    if !items.isEmpty {
                        MonthStrip(year: year, dated: items.filter { $0.date != nil }, today: today, month: $month)
                    }
                }
                if items.isEmpty { YearEmptyView(year: year, goals: goals, onAdd: onAdd) } else {
                    BoardGrid(items: items, today: today, lit: month == nil ? nil : focus.ids, nearID: near?.id, onAdd: onAdd, onTap: open)
                    YearFocusView(focus: focus)
                    if let near, month == nil {
                        Text("\(near.title) makes a line")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .pageContentInsets()
            .homeZoom(isShown: isShown, hiddenScale: 1.5)
        }
        .overlay {
            if celebration > 0 {
                ConfettiView(origin: UnitPoint(x: 0.5, y: 0.3)).id(celebration).ignoresSafeArea()
            }
        }
        .sheet(item: $openGoal) { goal in
            GoalSheet(goal: goal, goals: goals, habits: habits, onOpenHabit: { habit in
                openGoal = nil
                onOpenHabit(habit)
            })
        }
        .onChange(of: lines.made.count) { old, new in
            guard new > old, isShown else { return }
            celebrate()
        }
        .onChange(of: done) { old, new in
            // A square filled is worth a moment; a line, the bigger one, has
            // its own.
            guard isShown, new.count == old.count + 1, new.isSuperset(of: old) else { return }
            celebrate()
        }
    }

    private func celebrate() {
        Haptics.celebrate()
        SoundEffects.perfectDay()
        celebration += 1
    }

    private func open(_ item: BoardItem) {
        Haptics.light()
        if item.isHabit {
            habits.first { $0.id == item.id }.map(onOpenHabit)
        } else {
            openGoal = goals.first { $0.id == item.id }
        }
    }

    // MARK: - Header

    /// The year, and the way to the others once there is more than one.
    @ViewBuilder
    private var title: some View {
        let years = years
        if years.count > 1 {
            Menu {
                Picker("Year", selection: $year) {
                    ForEach(years, id: \.self) { Text(String($0)).tag($0) }
                }
            } label: {
                PageTopTitle(text: String(year), hasMenu: true)
            }
            .buttonStyle(GlassPressStyle())
            .onChange(of: year) { month = nil; Haptics.selection() }
        } else {
            PageTopTitle(text: String(year), hasMenu: false)
        }
    }

    /// Years with a goal, this one, and next year from October on.
    private var years: [Int] {
        let calendar = Calendar.current
        let now = calendar.component(.year, from: dayTracker.today)
        var years = Set(goals.map(\.year)).union([now, year])
        if calendar.component(.month, from: dayTracker.today) >= 10 { years.insert(now + 1) }
        return years.sorted(by: >)
    }
}
