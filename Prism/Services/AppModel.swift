import SwiftUI

/// Orchestrates the app: holds the photo library, builds the on-device index, and answers
/// searches. Views observe this and nothing else.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var index = PhotoIndex()
    @Published private(set) var isIndexing = false
    @Published private(set) var indexingProgress = 0.0
    @Published private(set) var source: Source = .samples
    @Published var query = ""
    @Published private(set) var results: [ScoredPhoto] = []

    enum Source: String { case samples = "Sample gallery", library = "Photo library" }

    private let imageEmbedder: ImageEmbedder = ResilientImageEmbedder()
    private let textMatcher = TextSemanticMatcher()
    private let clip = MobileCLIPEmbedder()   // nil unless a model is bundled

    /// True when true text→pixel CLIP search is available; otherwise we use NLEmbedding-over-labels.
    var clipAvailable: Bool { clip != nil }
    var textSearchAvailable: Bool { clip != nil || textMatcher.isAvailable }

    var photos: [PhotoItem] { index.photos }
    var smartAlbums: [PhotoIndex.Cluster] { index.clusters(k: 6) }

    // MARK: - Loading & indexing

    func loadSamples() async {
        source = .samples
        await build(with: SampleGallery.generate())
    }

    func loadLibrary() async {
        let items = await PhotoLibrary.recentThumbnails()
        guard !items.isEmpty else { return }   // keep samples if library is empty/denied
        source = .library
        await build(with: items)
    }

    private func build(with items: [PhotoItem]) async {
        isIndexing = true
        indexingProgress = 0
        results = []
        query = ""

        let embedder = imageEmbedder
        // Embed off the main actor; Vision is CPU/Neural-Engine bound.
        let embedded: [PhotoItem] = await Task.detached(priority: .userInitiated) {
            var out: [PhotoItem] = []
            for var item in items {
                if let cg = item.image.cgImage {
                    item.embedding = try? embedder.embed(cg)
                }
                out.append(item)
            }
            return out
        }.value

        index = PhotoIndex(embedded)
        isIndexing = false
        indexingProgress = 1
    }

    // MARK: - Search

    func runSearch() {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { results = []; return }

        // 1. True CLIP text→pixel search, if a model is installed.
        if let clip, let qv = try? clip.embedText(q) {
            results = index.nearest(to: qv, k: 24)
            return
        }
        // 2. Fallback: semantic match of the query against each photo's scene label.
        let scored = index.photos.compactMap { photo -> ScoredPhoto? in
            guard !photo.label.isEmpty else { return nil }
            let s = textMatcher.similarity(q, photo.label)
            return s > 0 ? ScoredPhoto(photo: photo, score: s) : nil
        }
        results = scored.sorted { $0.score > $1.score }.prefix(24).map { $0 }
    }

    func similar(to photo: PhotoItem) -> [ScoredPhoto] {
        index.similar(to: photo, k: 12)
    }
}
