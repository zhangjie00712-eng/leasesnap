import Foundation
import ImageIO
import UIKit

final class ImageStorageService {
    let mediaDirectory: URL
    private let thumbnailCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 120
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        self.mediaDirectory = appSupport
            .appendingPathComponent("LeaseSnap", isDirectory: true)
            .appendingPathComponent("Media", isDirectory: true)
        try? FileManager.default.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
    }

    func url(for filename: String) -> URL {
        mediaDirectory.appendingPathComponent(filename)
    }

    func saveJPEG(_ image: UIImage, quality: CGFloat = 0.85, maxDimension: CGFloat = 1800) throws -> String {
        try FileManager.default.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
        let resized = downsize(image, maxDimension: maxDimension)
        guard let data = resized.jpegData(compressionQuality: quality) else {
            throw NSError(domain: "LeaseSnap.ImageStorage", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode JPEG."])
        }
        let filename = "\(UUID().uuidString).jpg"
        try data.write(to: url(for: filename), options: .atomic)
        return filename
    }

    func savePNG(_ image: UIImage) throws -> String {
        try FileManager.default.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
        guard let data = image.pngData() else {
            throw NSError(domain: "LeaseSnap.ImageStorage", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG."])
        }
        let filename = "\(UUID().uuidString).png"
        try data.write(to: url(for: filename), options: .atomic)
        return filename
    }

    func loadImage(filename: String?) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let fileURL = url(for: filename)
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        return UIImage(contentsOfFile: fileURL.path)
    }

    func loadThumbnail(filename: String?, maxPixelSize: CGFloat = 320) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let key = "\(filename)_\(Int(maxPixelSize))" as NSString
        if let cached = thumbnailCache.object(forKey: key) {
            return cached
        }
        let fileURL = url(for: filename)
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let image = UIImage(cgImage: cg)
        let bytes = cg.bytesPerRow * cg.height
        thumbnailCache.setObject(image, forKey: key, cost: bytes)
        return image
    }

    func deleteMedia(filename: String?) {
        guard let filename = filename, !filename.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(for: filename))
    }

    private func downsize(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension else { return image }
        let scale = maxDimension / longest
        let target = CGSize(width: floor(size.width * scale), height: floor(size.height * scale))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
