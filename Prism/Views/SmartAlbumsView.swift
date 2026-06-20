import SwiftUI

/// "Smart albums" = unsupervised k-means clusters over the on-device image embeddings.
/// No labels required — the grouping emerges from the photos themselves.
struct SmartAlbumsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            Group {
                if model.isIndexing {
                    ProgressView("Clustering on-device…")
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            ForEach(model.smartAlbums) { album in
                                albumSection(album)
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("Smart Albums")
        }
    }

    private func albumSection(_ album: PhotoIndex.Cluster) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title(for: album)).font(.headline)
                Spacer()
                Text("\(album.members.count)").font(.subheadline).foregroundStyle(.secondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(album.members) { photo in
                        NavigationLink {
                            PhotoDetailView(photo: photo)
                        } label: {
                            Image(uiImage: photo.image)
                                .resizable().scaledToFill()
                                .frame(width: 116, height: 116).clipped().cardCorner()
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    /// Name an album by its most common scene label, when labels exist; else a generic name.
    private func title(for album: PhotoIndex.Cluster) -> String {
        let labels = album.members.map(\.label).filter { !$0.isEmpty }
        guard let top = labels.mostCommon() else { return "Album \(album.id + 1)" }
        return top.capitalized
    }
}

private extension Array where Element == String {
    func mostCommon() -> String? {
        var counts: [String: Int] = [:]
        for e in self { counts[e, default: 0] += 1 }
        return counts.max { $0.value < $1.value }?.key
    }
}
