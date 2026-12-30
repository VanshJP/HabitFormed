import AVFoundation

/// The analyzer's own converter is iOS 27 only.
nonisolated final class Converter: @unchecked Sendable {
    let format: AVAudioFormat
    private var converter: AVAudioConverter?

    init(to format: AVAudioFormat) { self.format = format }

    func convert(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard buffer.format != format else { return buffer }
        if converter?.inputFormat != buffer.format {
            converter = AVAudioConverter(from: buffer.format, to: format)
            converter?.primeMethod = .none
        }
        let ratio = format.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
        guard let converter, let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return nil }
        nonisolated(unsafe) var pending: AVAudioPCMBuffer? = buffer
        var error: NSError?
        converter.convert(to: out, error: &error) { _, status in
            let next = pending
            pending = nil
            status.pointee = next == nil ? .noDataNow : .haveData
            return next
        }
        return error == nil ? out : nil
    }

    /// How loud, 0 to 1.
    static func level(_ buffer: AVAudioPCMBuffer) -> Double {
        guard let samples = buffer.floatChannelData?[0], buffer.frameLength > 0 else { return 0 }
        var sum: Float = 0
        for i in 0..<Int(buffer.frameLength) { sum += samples[i] * samples[i] }
        let decibels = 20 * log10(max(Double((sum / Float(buffer.frameLength)).squareRoot()), 1e-7))
        return min(max((decibels + 50) / 40, 0), 1)
    }
}
