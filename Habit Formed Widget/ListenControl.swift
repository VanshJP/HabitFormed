import AppIntents
import SwiftUI
import WidgetKit

/// For Control Center, the Lock Screen and the Action button.
struct ListenControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.vansh.Habit-Formed.listen") {
            ControlWidgetButton(action: ListenIntent()) { Label("Speak", systemImage: "mic.fill") }
        }
        .displayName("Speak a log")
        .description("Say what you did.")
    }
}
