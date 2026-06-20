import Foundation
import CoreGraphics
import CoreML
import Vision

/// A joint text+image embedder (CLIP-style): images and text land in the *same* vector
/// space, so a typed query can be matched directly against image pixels.
///
/// This is the seam for true "search by description over pixels." Drop in a converted
/// MobileCLIP Core ML model (image encoder + text encoder) and `MobileCLIPEmbedder`
/// activates automatically; until then the app uses Vision (visual similarity) + NLEmbedding
/// (semantic text-over-labels), both fully on-device. Nothing else in the app changes —
/// `PhotoIndex` just consumes `Embedding`s, wherever they come from.
protocol TextImageEmbedder {
    func embedImage(_ image: CGImage) throws -> Embedding
    func embedText(_ text: String) throws -> Embedding
}

/// Loads MobileCLIP Core ML models from the app bundle if present.
///
/// Integration (see README): add `mobileclip_image.mlpackage` and `mobileclip_text.mlpackage`
/// (converted via Apple's `ml-mobileclip`) to the Prism target. `isAvailable` reflects whether
/// both compiled models were found at launch.
struct MobileCLIPEmbedder: TextImageEmbedder {
    let imageModel: MLModel
    let textModel: MLModel

    /// Returns nil when the models aren't bundled, so callers can fall back gracefully.
    init?() {
        guard
            let imageURL = Bundle.main.url(forResource: "mobileclip_image", withExtension: "mlmodelc"),
            let textURL = Bundle.main.url(forResource: "mobileclip_text", withExtension: "mlmodelc"),
            let image = try? MLModel(contentsOf: imageURL),
            let text = try? MLModel(contentsOf: textURL)
        else { return nil }
        self.imageModel = image
        self.textModel = text
    }

    func embedImage(_ image: CGImage) throws -> Embedding {
        // Wire to the model's actual input/output names once a model is bundled.
        throw EmbedError.noModel
    }

    func embedText(_ text: String) throws -> Embedding {
        throw EmbedError.noModel
    }
}
