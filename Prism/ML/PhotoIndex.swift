import Foundation

/// In-memory vector index over embedded photos: nearest-neighbor search and k-means
/// clustering ("smart albums"). Brute-force cosine search is plenty for a phone-sized
/// library and keeps the logic transparent; swap in an ANN structure (HNSW) at scale.
struct PhotoIndex {
    private(set) var photos: [PhotoItem]

    init(_ photos: [PhotoItem] = []) { self.photos = photos }

    var embeddedPhotos: [PhotoItem] { photos.filter { $0.embedding != nil } }

    // MARK: - Search

    /// k nearest photos to a query embedding, by cosine similarity (descending).
    func nearest(to query: Embedding, k: Int = 12, excluding excludedID: String? = nil) -> [ScoredPhoto] {
        embeddedPhotos
            .filter { $0.id != excludedID }
            .map { ScoredPhoto(photo: $0, score: query.cosineSimilarity(to: $0.embedding!)) }
            .sorted { $0.score > $1.score }
            .prefix(k)
            .map { $0 }
    }

    /// Photos visually similar to a given one (search-by-example).
    func similar(to photo: PhotoItem, k: Int = 12) -> [ScoredPhoto] {
        guard let e = photo.embedding else { return [] }
        return nearest(to: e, k: k, excluding: photo.id)
    }

    // MARK: - Smart albums (k-means)

    struct Cluster: Identifiable {
        let id: Int
        let centroid: Embedding
        let members: [PhotoItem]
    }

    /// Group the library into `k` visual clusters. Deterministic (seeded) so albums are stable
    /// across launches and tests.
    func clusters(k: Int = 4, iterations: Int = 12, seed: UInt64 = 42) -> [Cluster] {
        let pts = embeddedPhotos
        guard pts.count >= k, let dim = pts.first?.embedding?.values.count else {
            return pts.isEmpty ? [] : [Cluster(id: 0, centroid: pts[0].embedding!, members: pts)]
        }

        var rng = SplitMix64(seed: seed)
        // k-means++-lite: pick distinct random starting centroids.
        var centroids: [[Float]] = pts.shuffled(using: &rng).prefix(k).map { $0.embedding!.values }
        var assignment = [Int](repeating: 0, count: pts.count)

        for _ in 0..<iterations {
            // Assign each point to its nearest centroid (cosine).
            for (i, p) in pts.enumerated() {
                let v = p.embedding!
                var best = 0
                var bestSim = -Float.greatestFiniteMagnitude
                for c in 0..<k {
                    let sim = v.cosineSimilarity(to: Embedding(centroids[c]))
                    if sim > bestSim { bestSim = sim; best = c }
                }
                assignment[i] = best
            }
            // Recompute centroids as the mean of their members.
            var sums = Array(repeating: [Float](repeating: 0, count: dim), count: k)
            var counts = [Int](repeating: 0, count: k)
            for (i, p) in pts.enumerated() {
                let c = assignment[i]
                let v = p.embedding!.values
                for d in 0..<dim { sums[c][d] += v[d] }
                counts[c] += 1
            }
            for c in 0..<k where counts[c] > 0 {
                for d in 0..<dim { sums[c][d] /= Float(counts[c]) }
                centroids[c] = sums[c]
            }
        }

        var buckets = Array(repeating: [PhotoItem](), count: k)
        for (i, p) in pts.enumerated() { buckets[assignment[i]].append(p) }
        return (0..<k)
            .map { Cluster(id: $0, centroid: Embedding(centroids[$0]), members: buckets[$0]) }
            .filter { !$0.members.isEmpty }
    }
}

/// Tiny deterministic RNG so clustering/tests are reproducible.
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
