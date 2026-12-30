import Foundation
import SwiftData
import WidgetKit

/// The one store, in the App Group so the widget reads it too.
enum Store {
    static let group = "group.com.vansh.Habit-Formed"

    /// The old app's `default.store` is a different file and is left alone.
    static let container: ModelContainer = {
        let schema = Schema([Goal.self, Leg.self, Step.self, Reading.self])
        let configuration: ModelConfiguration
        if Demo.isOn || Demo.isTesting {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else {
            let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) ?? .applicationSupportDirectory
            configuration = ModelConfiguration(schema: schema, url: folder.appending(path: "Summits.store"), cloudKitDatabase: .none)
        }
        do {
            let container = try ModelContainer(for: schema, configurations: configuration)
            Demo.fill(container.mainContext)
            return container
        } catch {
            fatalError("The store would not open: \(error)")
        }
    }()

    static var context: ModelContext { container.mainContext }

    static func goals() -> [Goal] {
        (try? context.fetch(FetchDescriptor<Goal>(sortBy: [SortDescriptor(\.place)]))) ?? []
    }

    static func goal(_ id: UUID) -> Goal? { goals().first { $0.id == id } }

    /// Set by the app, to rebuild the reminder. The widget has none.
    static var afterChange: () -> Void = {}

    /// Call after every write.
    static func didChange() {
        try? context.save()
        WidgetCenter.shared.reloadAllTimelines()
        afterChange()
    }
}
