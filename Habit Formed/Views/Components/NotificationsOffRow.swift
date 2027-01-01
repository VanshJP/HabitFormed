import SwiftUI

/// Under a reminder that is on while iOS has the app's notifications turned off, so
/// it never fails quietly.
struct NotificationsOffRow: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button("Notifications are off. Turn on in Settings") {
            if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
        }
        .font(.subheadline)
    }
}
