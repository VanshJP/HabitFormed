#if DEBUG
import Foundation

extension WorkoutWatch {
    /// `-workouts "pickleball 72|hiit 25"`: as if they had just ended, in minutes.
    static func showDemo() {
        guard Demo.isOn, let said = UserDefaults.standard.string(forKey: "workouts") else { return }
        take(said.split(separator: "|").compactMap { part in
            let words = part.split(separator: " ")
            guard let minutes = words.last.flatMap({ Double($0) }), let id = WorkoutRule.read(words.dropLast().joined(separator: " "))?.picked.min() else { return nil }
            return Workout(kind: WorkoutKind(id: id), start: max(.now.addingTimeInterval(-minutes * 60), Date.now.startOfDay), end: .now, minutes: minutes)
        })
    }
}
#endif
