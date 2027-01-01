import SwiftUI
import WidgetKit

@main
struct HabitFormedWidgets: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        TimerActivity()
        ListenControl()
    }
}
