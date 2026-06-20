import Foundation

/// A dense feature vector with cosine-similarity helpers.
///
/// Stored as `[Float]` so it is `Codable` and cheap to persist. The values come from an
/// on-device neural network — Vision's image feature-print model for pixels, Apple's
/// `NLEmbedding` for words, or a CLIP encoder when one is installed. Everything stays on
/// the device; no embedding is ever uploaded.
struct Embedding: Codable, Equatable {
    let values: [Float]

    init(_ values: [Float]) { self.values = values }

    var magnitude: Float {
        var sum: Float = 0
        for v in values { sum += v * v }
        return sqrt(sum)
    }

    /// Cosine similarity in [-1, 1]; 1 = identical direction. The standard metric for
    /// comparing semantic embeddings (scale-invariant, unlike raw L2).
    func cosineSimilarity(to other: Embedding) -> Float {
        guard values.count == other.values.count, !values.isEmpty else { return 0 }
        var dot: Float = 0
        for i in 0..<values.count { dot += values[i] * other.values[i] }
        let denom = magnitude * other.magnitude
        return denom == 0 ? 0 : dot / denom
    }
}
