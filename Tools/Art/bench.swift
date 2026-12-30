// Bakes one instrument: bench <wheel1...wheel6 | key-up | key-rest | key-down | week-up | week-rest | week-down | scale | bar-up | bar-rest | bar-down | bar-deep> <day|night> <passes> <folder>
import AppKit
import Metal

struct U { var w: UInt32 = 1206, h: UInt32 = 780, frame: UInt32 = 0, scene: UInt32 = 0, count: UInt32 = 0, look: UInt32 = 0; var ppu: Float = 300, lift: Float = 0, rest: Float = 0 }
let (name, look, passes, folder) = (CommandLine.arguments[1], CommandLine.arguments[2], Int(CommandLine.arguments[3])!, CommandLine.arguments[4])
var u = U()
u.look = ["day": 0, "night": 1][look]!
if name.hasPrefix("wheel") {
    u.count = UInt32(name.suffix(1))!
} else {
    u.scene = name.hasPrefix("key") ? 1 : name.hasPrefix("week") ? 2 : name.hasPrefix("bar") ? 4 : 3
    // How far a key stands out of the panel: to be pressed today, resting, or
    // done and a little into it. In a week only the middle one is ever today's.
    // Deep is under a finger, past where it catches.
    let heights: [Substring: Float] = ["up": 0.26, "rest": 0.10, "down": -0.05, "deep": -0.14]
    let state = name.split(separator: "-").last!
    u.lift = heights[state] ?? 0
    if u.scene == 4, state == "up" { u.lift = 0.24 }
    u.rest = state == "down" ? u.lift : heights["rest"]!
}
let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
let source = try! String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "bench.metal"), encoding: .utf8)
let trace = try! device.makeComputePipelineState(function: device.makeLibrary(source: source, options: nil).makeFunction(name: "trace")!)
let (w, h) = (Int(u.w), Int(u.h))
let textures = (0..<3).map { _ in
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: w, height: h, mipmapped: false)
    d.usage = [.shaderRead, .shaderWrite]; d.storageMode = .shared
    return device.makeTexture(descriptor: d)!
}
for frame in 0..<passes {
    u.frame = UInt32(frame)
    let buffer = queue.makeCommandBuffer()!, encoder = buffer.makeComputeCommandEncoder()!
    encoder.setComputePipelineState(trace)
    for (i, t) in textures.enumerated() { encoder.setTexture(t, index: i) }
    encoder.setBytes(&u, length: MemoryLayout<U>.stride, index: 0)
    encoder.dispatchThreads(MTLSizeMake(w, h, 1), threadsPerThreadgroup: MTLSizeMake(16, 16, 1))
    encoder.endEncoding(); buffer.commit(); buffer.waitUntilCompleted()
    if let error = buffer.error { print(error) }
}
/// Raw light, already exposed, for finish.py: 32-bit floats, red green blue and cover.
for (part, texture) in zip(["base", "lit", "shine"], textures) {
    var pixels = [Float](repeating: 0, count: w * h * 4)
    texture.getBytes(&pixels, bytesPerRow: w * 16, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0)
    pixels = pixels.map { $0 / Float(passes) }
    try! pixels.withUnsafeBytes { Data($0) }.write(to: URL(fileURLWithPath: "\(folder)/\(name)-\(look)-\(part).raw"))
}
