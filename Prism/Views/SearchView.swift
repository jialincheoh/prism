import SwiftUI

struct SearchView: View {
    @EnvironmentObject var model: AppModel
    @State private var detailPhoto: PhotoItem?
    @State private var showDetail = false

    var body: some View {
        NavigationStack {
            Group {
                if model.isIndexing {
                    indexing
                } else if model.query.isEmpty {
                    gallery(title: "\(model.photos.count) photos · \(model.source.rawValue)",
                            photos: model.photos)
                } else if model.results.isEmpty {
                    ContentUnavailableView.search(text: model.query)
                } else {
                    gallery(title: "\(model.results.count) results for “\(model.query)”",
                            photos: model.results.map(\.photo))
                }
            }
            .navigationTitle("Prism")
            .searchable(text: $model.query, prompt: searchPrompt)
            .onChange(of: model.query) { _, _ in model.runSearch() }
            .navigationDestination(isPresented: $showDetail) {
                if let detailPhoto { PhotoDetailView(photo: detailPhoto) }
            }
            .onChange(of: model.isIndexing) { _, indexing in
                // `-uiDetail ocean` deep-links into a photo's "visually similar" view.
                guard !indexing else { return }
                if let scene = UserDefaults.standard.string(forKey: "uiDetail"),
                   let match = model.photos.first(where: { $0.label == scene }) {
                    detailPhoto = match
                    showDetail = true
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Task { await model.loadLibrary() } } label: {
                        Image(systemName: "photo.on.rectangle.angled")
                    }
                    .accessibilityLabel("Index my photo library")
                }
            }
        }
    }

    private var searchPrompt: String {
        model.clipAvailable ? "Search photos by description"
                            : "Search by scene — try “beach” or “woods”"
    }

    private func gallery(title: String, photos: [PhotoItem]) -> some View {
        ScrollView {
            HStack {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal)

            if !model.clipAvailable && model.query.isEmpty {
                modeBanner
            }

            LazyVGrid(columns: Theme.grid, spacing: 8) {
                ForEach(photos) { photo in
                    NavigationLink {
                        PhotoDetailView(photo: photo)
                    } label: {
                        Image(uiImage: photo.image)
                            .resizable().scaledToFill()
                            .frame(height: 104).clipped().cardCorner()
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }

    private var indexing: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Indexing photos on-device…").foregroundStyle(.secondary)
        }
    }

    private var modeBanner: some View {
        Label("Text search runs on-device via NLEmbedding (matches scenes by meaning). Add a MobileCLIP model for pixel-level search.",
              systemImage: "cpu")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.accent.opacity(0.08))
            .cardCorner()
            .padding(.horizontal)
    }
}
