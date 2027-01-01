import FoundationModels
import ImageIO
import Vision

/// Goals on paper, read from a photo on the device: where the writing is, and then
/// each goal by itself from up close, where the model reads a hand far better than
/// a page of it at once.
enum SheetReader {
    /// Without examples: their numbers came back as if they were on the paper.
    private static let instructions = """
    You read one handwritten goal for the year from a photo. \
    Answer with only its words on one line, spelled correctly, with every number and sign as written.
    """
    /// Long enough for the smallest writing, in pixels.
    nonisolated private static let side = 2_400

    /// Each goal as soon as it is read, in the order of the page.
    static func goals(in photo: Data) -> AsyncStream<String> {
        AsyncStream { found in
            let task = Task {
                if let image = await image(photo) {
                    for square in SheetLines.goals(await lines(in: image)) {
                        guard !Task.isCancelled else { break }
                        let text = await read(square, in: image)
                        if SheetLines.isGoal(text) { found.yield(text) }
                    }
                }
                found.finish()
            }
            found.onTermination = { _ in task.cancel() }
        }
    }

    /// The right way up, and no larger than it has to be.
    @concurrent nonisolated private static func image(_ data: Data) async -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
                                        kCGImageSourceThumbnailMaxPixelSize: side]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }

    private static func lines(in image: CGImage) async -> [SheetLines.Line] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        let size = CGSize(width: image.width, height: image.height)
        return ((try? await request.perform(on: image)) ?? []).compactMap { seen in
            seen.topCandidates(1).first.map { .init(text: $0.string, box: seen.boundingBox.toImageCoordinates(size, origin: .upperLeft)) }
        }
    }

    /// What the model makes of it, or without one what the letters looked like.
    private static func read(_ square: [SheetLines.Line], in image: CGImage) async -> String {
        let seen = square.map(\.text).joined(separator: " ")
        guard #available(iOS 27, *), HeardModel.isThere, let part = image.cropping(to: SheetLines.frame(of: square)) else { return seen }
        let session = LanguageModelSession(model: SystemLanguageModel(guardrails: .permissiveContentTransformations), instructions: instructions)
        let answer = await inTime(8) {
            try await session.respond(options: GenerationOptions(samplingMode: .greedy)) {
                "What does it say?"
                Attachment(part)
            }.content
        }
        return SheetLines.tidy(answer ?? "", or: seen)
    }
}
