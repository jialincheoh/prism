import Foundation
import NaturalLanguage

/// On-device semantic text search using Apple's `NLEmbedding` word vectors.
///
/// When no CLIP model is installed, plain-language queries are matched against each photo's
/// scene labels by *meaning*, not string equality — so "beach" finds "ocean", "woods" finds
/// "forest". Runs entirely on-device via the Natural Language framework (no download, no
/// network). A multi-word query/label is represented by the mean of its word vectors.
struct TextSemanticMatcher {
    private let embedding: NLEmbedding?

    init(language: NLLanguage = .english) {
        self.embedding = NLEmbedding.wordEmbedding(for: language)
    }

    var isAvailable: Bool { embedding != nil }

    /// Mean word-vector for a phrase, as an `Embedding`. Nil if no tokens are in vocabulary.
    func vector(for phrase: String) -> Embedding? {
        guard let embedding else { return nil }
        let words = phrase.lowercased().split { !$0.isLetter }.map(String.init)
        var sum: [Double]?
        var hits = 0
        for word in words {
            guard let vec = embedding.vector(for: word) else { continue }
            if sum == nil { sum = vec } else { for i in 0..<vec.count { sum![i] += vec[i] } }
            hits += 1
        }
        guard let sum, hits > 0 else { return nil }
        return Embedding(sum.map { Float($0 / Double(hits)) })
    }

    /// Semantic similarity in [0, 1]-ish between two phrases (0 when either is out-of-vocab).
    func similarity(_ a: String, _ b: String) -> Float {
        guard let va = vector(for: a), let vb = vector(for: b) else { return 0 }
        return va.cosineSimilarity(to: vb)
    }
}
