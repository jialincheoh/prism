import Foundation
import Vision
import CoreGraphics

enum EmbedError: Error { case noResult, noModel }

/// Anything that turns an image into an `Embedding`.
protocol ImageEmbedder {
    func embed(_ image: CGImage) throws -> Embedding
}

/// Image embedder backed by Apple's built-in Vision feature-print network.
///
/// `VNGenerateImageFeaturePrintRequest` runs a neural net entirely on-device (works in the
/// Simulator, no model file to ship) and returns a ~768-dim descriptor. We unpack it into a
/// plain `[Float]` so we control the similarity math, persistence, and clustering.
struct VisionImageEmbedder: ImageEmbedder {
    func embed(_ image: CGImage) throws -> Embedding {
        let request = VNGenerateImageFeaturePrintRequest()
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        try handler.perform([request])
        guard let observation = request.results?.first as? VNFeaturePrintObservation else {
            throw EmbedError.noResult
        }
        let count = observation.elementCount
        let floats: [Float] = observation.data.withUnsafeBytes { raw in
            let buffer = raw.bindMemory(to: Float.self)
            return Array(buffer.prefix(count))
        }
        return Embedding(floats)
    }
}

/// Portable fallback embedder: a downsampled spatial color descriptor.
///
/// Renders the image into an NxN grid and emits the per-cell RGB means as a vector. It is
/// deterministic and runs anywhere (no Neural Engine), which matters because Vision's
/// feature-print model cannot initialize on the iOS Simulator. For natural photos it's
/// coarser than the neural descriptor, but it still captures palette + spatial layout — enough
/// for meaningful similarity and clustering, and it makes the app demoable everywhere.
struct ColorTextureEmbedder: ImageEmbedder {
    let grid = 8

    func embed(_ image: CGImage) throws -> Embedding {
        let n = grid
        var pixels = [UInt8](repeating: 0, count: n * n * 4)
        let space = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: &pixels, width: n, height: n, bitsPerComponent: 8,
                                  bytesPerRow: n * 4, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
            throw EmbedError.noResult
        }
        ctx.interpolationQuality = .medium
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: n, height: n))

        var values = [Float](); values.reserveCapacity(n * n * 3)
        for cell in 0..<(n * n) {
            values.append(Float(pixels[cell * 4 + 0]) / 255)
            values.append(Float(pixels[cell * 4 + 1]) / 255)
            values.append(Float(pixels[cell * 4 + 2]) / 255)
        }
        return Embedding(values)
    }
}

/// Uses the neural Vision embedder when it's available (real devices) and transparently falls
/// back to the portable descriptor when it isn't (Simulator). Same `Embedding` either way, so
/// the rest of the app is oblivious.
struct ResilientImageEmbedder: ImageEmbedder {
    private let primary = VisionImageEmbedder()
    private let fallback = ColorTextureEmbedder()

    func embed(_ image: CGImage) throws -> Embedding {
        if let neural = try? primary.embed(image) { return neural }
        return try fallback.embed(image)
    }
}
