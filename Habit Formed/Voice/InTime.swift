import Foundation

/// What `work` comes to, or nothing once the time is up, whether or not it
/// stops when told to.
func inTime<Value>(_ seconds: Double, _ work: @escaping () async throws -> Value) async -> Value? {
    await withCheckedContinuation { continuation in
        var isAnswered = false
        func answer(_ value: Value?) {
            guard !isAnswered else { return }
            isAnswered = true
            continuation.resume(returning: value)
        }
        let working = Task { answer(try? await work()) }
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            working.cancel()
            answer(nil)
        }
    }
}
