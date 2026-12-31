import AVFoundation
import Speech

/// One stretch of speech being written down. No audio session here, so a file
/// goes through exactly what the microphone does. What comes in before `begin`
/// waits, so nobody has to wait for the model before they speak.
final class Hearing {
    let format: AVAudioFormat
    let feed: AsyncStream<AnalyzerInput>.Continuation
    /// Everything said so far.
    private(set) var text = ""
    private let analyzer: SpeechAnalyzer
    private let words: DictationTranscriber
    private let sound: AsyncStream<AnalyzerInput>
    private let vocabulary: [String]
    private var results: Task<Void, Never>?

    struct Unavailable: Error {}

    init(vocabulary: [String]) async throws {
        guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: .current) else { throw Unavailable() }
        let words = DictationTranscriber(locale: locale, preset: .progressiveShortDictation)
        if let request = try await AssetInventory.assetInstallationRequest(supporting: [words]) {
            try await request.downloadAndInstall()
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [words]) else { throw Unavailable() }
        (self.format, self.words, self.vocabulary) = (format, words, vocabulary)
        // Kept for a while after, as one sentence often follows another.
        analyzer = SpeechAnalyzer(modules: [words], options: .init(priority: .userInitiated, modelRetention: .lingering))
        (sound, feed) = AsyncStream.makeStream(of: AnalyzerInput.self)
    }

    /// Loads the model and starts on what has come in by now.
    func begin() async throws {
        let context = AnalysisContext()
        context.contextualStrings[.general] = vocabulary
        try await analyzer.setContext(context)
        try await analyzer.start(inputSequence: sound)
        results = Task { [weak self, words] in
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
