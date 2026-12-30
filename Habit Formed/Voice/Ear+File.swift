#if DEBUG
import AVFoundation
import Speech

extension Ear {
    /// A recording in place of the microphone, at the pace it was spoken,
    /// followed by quiet, so the whole path runs including the stop.
    func listen(file url: URL, vocabulary: [String]) async -> String? {
        var playing: Task<Void, Never>?
        defer { playing?.cancel() }
        return await run(vocabulary) { hearing in
            let file = try AVAudioFile(forReading: url)
            let converter = Converter(to: hearing.format)
            let chunk = AVAudioFrameCount(file.processingFormat.sampleRate / 10)
            playing = Task {
                while !Task.isCancelled, file.framePosition < file.length {
                    guard let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: chunk),
                          (try? file.read(into: buffer)) != nil, buffer.frameLength > 0 else { break }
                    self.heard(Converter.level(buffer))
                    if let ready = converter.convert(buffer) { hearing.feed.yield(AnalyzerInput(buffer: ready)) }
                    try? await Task.sleep(for: .milliseconds(100))
                }
                self.heard(0)
            }
            return true
        }
    }
}
#endif
