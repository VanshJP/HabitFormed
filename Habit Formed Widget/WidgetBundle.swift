import SwiftUI
import WidgetKit

@main
struct Habit_Formed_WidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        ListenControl()
    }
}
