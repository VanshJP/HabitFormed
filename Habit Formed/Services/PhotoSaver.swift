import Photos
import UIKit

/// Adds a card to Photos, asking only to add, never to look.
nonisolated enum PhotoSaver {
    /// False when Photos is off for the app or the save failed.
    static func save(_ image: UIImage) async -> Bool {
        guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) == .authorized else { return false }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            return true
        } catch {
            return false
        }
    }
}
