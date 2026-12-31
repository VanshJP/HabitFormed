import AVFoundation
import Speech

/// The microphone, poured into the analyzer.
final class Microphone {
    private let engine = AVAudioEngine()
    private var isTapped = false

    func start(into feed: AsyncStream<AnalyzerInput>.Continuation, as format: AVAudioFormat,
               level: @escaping @Sendable (Double) -> Void) async throws {
        #if os(iOS)
        try await Self.open()
        #endif
        // A missing input would crash the tap.
        guard engine.inputNode.outputFormat(forBus: 0).sampleRate > 0 else { throw Hearing.Unavailable() }
        Self.tap(engine.inputNode, into: feed, as: format, level: level)
        isTapped = true
        engine.prepare()
        try engine.start()
    }

    #if os(iOS)
    /// Off the main thread: it can take a while, and the key is on its way down.
    @concurrent private nonisolated static func open() async throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        // Without this, haptics go quiet while recording.
        try session.setAllowHapticsAndSystemSoundsDuringRecording(true)
        try session.setActive(true)
    }
    #endif

    /// nonisolated: the tap runs on an audio thread.
    private nonisolated static func tap(_ input: AVAudioInputNode, into feed: AsyncStream<AnalyzerInput>.Continuation,
                                        as format: AVAudioFormat, level: @escaping @Sendable (Double) -> Void) {
        let converter = Converter(to: format)
        input.installTap(onBus: 0, bufferSize: 2048, format: input.outputFormat(forBus: 0)) { @Sendable buffer, _ in
            level(Converter.level(buffer))
            if let ready = converter.convert(buffer) { feed.yield(AnalyzerInput(buffer: ready)) }
        }
    }

    func stop() {
        guard isTapped else { return }
        isTapped = false
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}
