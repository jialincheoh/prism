import UIKit

/// One indexable photo. `image` is what we display and embed; `label` is a scene tag used by
/// the sample gallery and by NLEmbedding text search (real library photos have no label).
struct PhotoItem: Identifiable {
    let id: String
    let image: UIImage
    var label: String
    var embedding: Embedding?

    init(id: String, image: UIImage, label: String = "", embedding: Embedding? = nil) {
        self.id = id
        self.image = image
        self.label = label
        self.embedding = embedding
    }
}

/// A ranked search hit.
struct ScoredPhoto: Identifiable {
    let photo: PhotoItem
    let score: Float
    var id: String { photo.id }
}
