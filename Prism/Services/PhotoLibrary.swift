import UIKit
import Photos

/// Thin PhotoKit wrapper: requests read access and loads recent photos as thumbnails.
/// Optional — the app is fully functional on the generated sample gallery, which matters in
/// the Simulator where the library is usually empty.
enum PhotoLibrary {

    static func requestAccess() async -> Bool {
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return status == .authorized || status == .limited
    }

    /// Load up to `limit` recent photos as square thumbnails on a background queue.
    static func recentThumbnails(limit: Int = 60, side: CGFloat = 320) async -> [PhotoItem] {
        guard await requestAccess() else { return [] }

        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = limit
        let assets = PHAsset.fetchAssets(with: .image, options: options)

        let manager = PHImageManager.default()
        let request = PHImageRequestOptions()
        request.deliveryMode = .highQualityFormat
        request.resizeMode = .exact
        request.isSynchronous = true
        let target = CGSize(width: side, height: side)

        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var items: [PhotoItem] = []
                assets.enumerateObjects { asset, _, _ in
                    manager.requestImage(for: asset, targetSize: target,
                                         contentMode: .aspectFill, options: request) { image, _ in
                        if let image {
                            items.append(PhotoItem(id: asset.localIdentifier, image: image, label: ""))
                        }
                    }
                }
                continuation.resume(returning: items)
            }
        }
    }
}
