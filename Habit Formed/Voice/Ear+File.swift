#if DEBUG
import AVFoundation
import Speech

extension Ear {
    /// A recording in place of the microphone, at the pace it was spoken,
    /// followed by quiet, so the whole path runs including the stop.
    func listen(file url: URL, vocabulary: [String], isGoal: Bool = false) async -> String? {
        var playing: Task<Void, Never>?
        defer { playing?.cancel() }
        return await run(vocabulary, isGoal: isGoal) { hearing in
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

    /// `-speak "I want to run a marathon"`: what every microphone hears, word by
    /// word, where there is no speech recognition to look at it with.
    static var script: String? { Demo.isOn ? UserDefaults.standard.string(forKey: "speak") : nil }

    func play(_ script: String, isGoal: Bool) async -> String? {
        var heard = ""
        let speaking = Task {
            for word in script.split(separator: " ") {
                try? await Task.sleep(for: .milliseconds(260))
                heard += (heard.isEmpty ? "" : " ") + word
                self.heard(.random(in: 0.4...0.9))
            }
        }
        defer { speaking.cancel() }
        return await act(isGoal: isGoal) { heard }
    }
}
#endif

extension Ear {
    /// There is something to play, so a screen that can listen does.
    static var isScripted: Bool {
        #if DEBUG
        script != nil
        #else
        false
        #endif
    }
}
