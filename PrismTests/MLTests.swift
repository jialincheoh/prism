import XCTest
import UIKit
@testable import Prism

/// Proves the on-device search stack works: Vision embeddings are real and deterministic,
/// cosine search ranks correctly, k-means recovers known groups, and NLEmbedding text search
/// matches by meaning. This is the evidence behind the README's ML claims.
final class MLTests: XCTestCase {

    // MARK: - Embedding math

    func testCosineSimilarityBounds() {
        let a = Embedding([1, 0, 0])
        let b = Embedding([1, 0, 0])
        let c = Embedding([0, 1, 0])
        XCTAssertEqual(a.cosineSimilarity(to: b), 1, accuracy: 1e-6, "identical vectors → 1")
        XCTAssertEqual(a.cosineSimilarity(to: c), 0, accuracy: 1e-6, "orthogonal vectors → 0")
    }

    // MARK: - Embedders

    /// The neural Vision embedder is verified when the hardware supports it; on the Simulator
    /// (no Neural Engine) it can't init, so we skip rather than fail — the app falls back.
    func testVisionEmbedderIsRealAndDeterministic() throws {
        let cg = solidImage(.red).cgImage!
        let embedder = VisionImageEmbedder()
        let e1: Embedding
        do { e1 = try embedder.embed(cg) }
        catch { throw XCTSkip("Vision feature print unavailable in this environment: \(error)") }

        let e2 = try embedder.embed(cg)
        XCTAssertGreaterThan(e1.values.count, 0, "Vision should return a non-empty descriptor")
        XCTAssertEqual(e1.cosineSimilarity(to: e2), 1, accuracy: 1e-4, "same image → same embedding")
    }

    /// The resilient embedder must produce a usable embedding everywhere (Vision or fallback).
    func testSimilarColorsRankAboveDifferentOnes() throws {
        let embedder = ResilientImageEmbedder()
        let red = try embedder.embed(solidImage(.red).cgImage!)
        let nearRed = try embedder.embed(solidImage(UIColor(red: 0.9, green: 0.05, blue: 0.05, alpha: 1)).cgImage!)
        let blue = try embedder.embed(solidImage(.blue).cgImage!)

        XCTAssertGreaterThan(red.cosineSimilarity(to: nearRed),
                             red.cosineSimilarity(to: blue),
                             "a near-red image should be closer to red than blue is")
    }

    // MARK: - Index search

    func testNearestNeighborSearchRanksByScene() {
        let photos = SampleGallery.generate(perCategory: 3)
        let embedder = ResilientImageEmbedder()
        let embedded = photos.map { p -> PhotoItem in
            var p = p; p.embedding = try? embedder.embed(p.image.cgImage!); return p
        }
        let index = PhotoIndex(embedded)
        let query = embedded.first { $0.label == "ocean" }!

        let hits = index.similar(to: query, k: 3)
        XCTAssertFalse(hits.isEmpty)
        // The nearest neighbor of an ocean image should also be an ocean image.
        XCTAssertEqual(hits.first?.photo.label, "ocean")
        XCTAssertFalse(hits.contains { $0.photo.id == query.id }, "query excluded from its own results")
    }

    // MARK: - Clustering

    func testClusteringSeparatesDistinctScenes() {
        // Two visually very different scene types should land in different clusters.
        let cats = ["ocean", "city"]
        var items: [PhotoItem] = []
        let embedder = ResilientImageEmbedder()
        for cat in cats {
            for v in 0..<4 {
                let img = SampleGallery.generate(perCategory: 5).first { $0.label == cat }!.image
                items.append(PhotoItem(id: "\(cat)-\(v)", image: img, label: cat,
                                       embedding: try? embedder.embed(img.cgImage!)))
            }
        }
        let clusters = PhotoIndex(items).clusters(k: 2)
        XCTAssertEqual(clusters.count, 2)
        // Each cluster should be dominated by a single scene type (purity > half).
        for cluster in clusters {
            let labels = cluster.members.map(\.label)
            let topCount = Dictionary(grouping: labels, by: { $0 }).values.map(\.count).max() ?? 0
            XCTAssertGreaterThan(Double(topCount) / Double(labels.count), 0.5, "clusters should be fairly pure")
        }
    }

    // MARK: - NLEmbedding text search

    func testSemanticTextMatchesRelatedScenes() throws {
        let matcher = TextSemanticMatcher()
        try XCTSkipUnless(matcher.isAvailable, "NLEmbedding model not present in this environment")
        // "beach" should be semantically closer to "ocean" than to "city".
        XCTAssertGreaterThan(matcher.similarity("beach", "ocean"),
                             matcher.similarity("beach", "city"))
    }

    // MARK: - Helpers

    private func solidImage(_ color: UIColor, side: CGFloat = 64) -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { ctx in
            color.setFill(); ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
        }
    }
}
