import AVFoundation
import Speech

/// One stretch of speech being written down. No audio session here, so a file
/// goes through exactly what the microphone does.
final class Hearing {
    let format: AVAudioFormat
    let feed: AsyncStream<AnalyzerInput>.Continuation
    /// Everything said so far.
    private(set) var text = ""
    private let analyzer: SpeechAnalyzer
    private var results: Task<Void, Never>?

    struct Unavailable: Error {}

    init(vocabulary: [String]) async throws {
        guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: .current) else { throw Unavailable() }
        let words = DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [words]) {
            try await request.downloadAndInstall()
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [words]) else { throw Unavailable() }
        self.format = format
        let context = AnalysisContext()
        context.contextualStrings[.general] = vocabulary
        analyzer = SpeechAnalyzer(modules: [words])
        try await analyzer.setContext(context)
        let (stream, feed) = AsyncStream.makeStream(of: AnalyzerInput.self)
        self.feed = feed
        try await analyzer.start(inputSequence: stream)
        results = Task { [weak self] in
            var final = ""
            do {
                for try await result in words.results {
                    let said = String(result.text.characters)
                    if result.isFinal { final += said }
                    self?.text = result.isFinal ? final : final + said
                }
            } catch {}
        }
    }

    func finish() async -> String {
        feed.finish()
        try? await analyzer.finalizeAndFinishThroughEndOfInput()
        await results?.value
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func cancel() {
        feed.finish()
        results?.cancel()
        Task { [analyzer] in await analyzer.cancelAndFinishNow() }
    }
}
