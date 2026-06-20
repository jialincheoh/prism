# Prism — on-device semantic photo search (iOS)

> Search your photos by meaning — *"forest"*, *"beach"* — and find visually similar shots. Everything runs **on-device**. No photo or embedding ever leaves the iPhone.

A native SwiftUI app demonstrating three on-device ML techniques working together, with a clean upgrade path to CLIP. Built to run with zero setup: it generates a labeled sample gallery so the experience is fully demoable in the Simulator, and indexes your real Photos library on a tap.

## Screenshots

| Gallery | Semantic search | Visually similar | Smart Albums |
|---|---|---|---|
| ![Gallery](screenshots/01_gallery.png) | ![Search](screenshots/02_search.png) | ![Similar](screenshots/03_similar.png) | ![Albums](screenshots/04_albums.png) |

The same techniques generalize across scenes — search ranks by meaning, and "visually similar" surfaces nearest neighbors with their cosine scores:

| Semantic search · "sunset" | Visually similar · city |
|---|---|
| ![Search sunset](screenshots/06_search_sunset.png) | ![Similar city](screenshots/05_similar_city.png) |

*"forest"/"sunset" rank matching scenes first by meaning; tapping a photo shows nearest neighbors by cosine similarity over on-device embeddings; Smart Albums are unsupervised k-means clusters.*

## On-device ML

Three complementary techniques, all running locally:

1. **Image embeddings — Apple Vision.** `VNGenerateImageFeaturePrintRequest` produces a neural descriptor per photo on the device's Neural Engine. Unpacked into a plain `[Float]` so we own the similarity math, persistence, and clustering.
2. **Semantic text search — Natural Language.** With no CLIP model installed, typed queries are matched against scene labels by *meaning* via `NLEmbedding` word vectors (so "beach" finds "ocean"). Multi-word phrases use the mean word vector.
3. **Smart Albums — k-means clustering.** Unsupervised grouping over the image embeddings (deterministic, seeded), so albums emerge from the photos themselves — no labels required.

Search itself is brute-force cosine nearest-neighbor — exact and transparent at phone-library scale; swap in an ANN index (HNSW) to scale.

### Graceful degradation (a deliberate engineering choice)
Vision's feature-print network needs the Neural Engine and **cannot initialize on the iOS Simulator**. Rather than break there, `ResilientImageEmbedder` uses the neural embedder when available (real devices) and transparently falls back to a portable spatial color-texture descriptor otherwise. The rest of the app consumes `Embedding`s and is oblivious to which produced them — so it always runs, everywhere.

### CLIP upgrade seam
True text→pixel search (typing *"sunset hikes with my dog"* and matching image content) needs a joint text+image space. `TextImageEmbedder` is the seam: drop in a converted **MobileCLIP** Core ML model (`mobileclip_image.mlmodelc` + `mobileclip_text.mlmodelc`, via Apple's `ml-mobileclip`) and `MobileCLIPEmbedder` activates automatically — `PhotoIndex` consumes the same `Embedding`s, so nothing else changes.

## Architecture

```
Prism/
  PrismApp.swift           App entry
  Models/PhotoItem.swift   Indexable photo + scored result
  ML/
    Embedding.swift        Float vector + cosine similarity
    ImageEmbedder.swift    Vision embedder, color-texture fallback, resilient wrapper
    TextImageEmbedder.swift CLIP seam (MobileCLIP loader)
    TextSearch.swift       NLEmbedding semantic text matcher
    PhotoIndex.swift       k-NN search + k-means clustering
  Services/
    AppModel.swift         Orchestration (ObservableObject)
    SampleGallery.swift    Core Graphics-generated labeled scenes
    PhotoLibrary.swift     PhotoKit loader (optional, real photos)
  Views/                   Search, PhotoDetail, SmartAlbums
```

Views observe `AppModel` and nothing else; embedding strategy and persistence sit behind protocols.

## Run it

Requires **Xcode 16+** (built/verified on iOS 17 target, iPhone 17 simulator).

```bash
brew install xcodegen && xcodegen generate   # if regenerating the project
open Prism.xcodeproj                          # pick a simulator, ⌘R
```

On the Simulator the app uses the generated sample gallery + color-texture embedder. On a real device it uses the Neural Engine via Vision. Tap the photo button (top-right) to index your real library.

## Tests

```bash
xcodebuild test -scheme Prism -destination 'platform=iOS Simulator,name=iPhone 17'
```

`PrismTests/MLTests.swift` proves the stack works on real pixels:
- cosine similarity bounds (identical → 1, orthogonal → 0);
- the Vision embedder is real and deterministic (auto-skips where the Neural Engine is unavailable, e.g. Simulator);
- the resilient embedder ranks a near-red image closer to red than blue;
- nearest-neighbor search returns same-scene photos and excludes the query itself;
- k-means recovers distinct scene groups (cluster purity > 0.5);
- NLEmbedding text search puts "beach" closer to "ocean" than to "city".

The tests are **hosted in the app target** (`TEST_HOST`) so Vision/Core ML can create a neural-engine context.

## License

MIT — see [LICENSE](LICENSE).
