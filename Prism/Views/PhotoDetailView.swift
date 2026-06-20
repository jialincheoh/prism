import SwiftUI

/// Full photo + "visually similar" results — search-by-example powered by Vision embeddings.
struct PhotoDetailView: View {
    @EnvironmentObject var model: AppModel
    let photo: PhotoItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(uiImage: photo.image)
                    .resizable().scaledToFit()
                    .frame(maxWidth: .infinity)
                    .cardCorner()

                Text("Visually similar")
                    .font(.headline)
                Text("Nearest neighbors by cosine similarity over on-device image embeddings.")
                    .font(.caption).foregroundStyle(.secondary)

                let similar = model.similar(to: photo)
                LazyVGrid(columns: Theme.grid, spacing: 8) {
                    ForEach(similar) { scored in
                        NavigationLink {
                            PhotoDetailView(photo: scored.photo)
                        } label: {
                            ZStack(alignment: .bottomTrailing) {
                                Image(uiImage: scored.photo.image)
                                    .resizable().scaledToFill()
                                    .frame(height: 104).clipped()
                                Text(String(format: "%.2f", scored.score))
                                    .font(.caption2.monospacedDigit().bold())
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Capsule())
                                    .padding(4)
                            }
                            .cardCorner()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
        .navigationTitle(photo.label.isEmpty ? "Photo" : photo.label.capitalized)
        .navigationBarTitleDisplayMode(.inline)
    }
}
