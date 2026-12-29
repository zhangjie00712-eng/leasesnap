import Foundation
import ImageIO
import UIKit

final class ImageStorageService {
    let mediaDirectory: URL
    private let imageCache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 120
        cache.totalCostLimit = 64 * 1024 * 1024
        return cache
    }()
    private let cacheLock = NSLock()
    private var cachedKeysByFilename: [String: Set<NSString>] = [:]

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
        let normalized = normalizedUp(image)
        let resized = downsize(normalized, maxDimension: maxDimension)
        guard let data = resized.jpegData(compressionQuality: quality) else {
            throw NSError(domain: "LeaseSnap.ImageStorage", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to encode JPEG."])
        }
        let filename = "\(UUID().uuidString).jpg"
        try data.write(to: url(for: filename), options: .atomic)
        evictCache(for: filename)
        return filename
    }

    func savePNG(_ image: UIImage) throws -> String {
        try FileManager.default.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
        let normalized = normalizedUp(image)
        guard let data = normalized.pngData() else {
            throw NSError(domain: "LeaseSnap.ImageStorage", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed to encode PNG."])
        }
        let filename = "\(UUID().uuidString).png"
        try data.write(to: url(for: filename), options: .atomic)
        evictCache(for: filename)
        return filename
    }

    func loadImage(filename: String?) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let key = "full:\(filename)" as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let fileURL = url(for: filename)
        guard FileManager.default.fileExists(atPath: fileURL.path),
              let image = UIImage(contentsOfFile: fileURL.path) else {
            return nil
        }
        storeInCache(image, key: key, filename: filename)
        return image
    }

    func loadThumbnail(filename: String?, maxPixelSize: CGFloat = 320) -> UIImage? {
        guard let filename = filename, !filename.isEmpty else { return nil }
        let bucket = max(64, Int(ceil(maxPixelSize)))
        let key = "thumb:\(bucket):\(filename)" as NSString
        if let cached = imageCache.object(forKey: key) {
            return cached
        }
        let fileURL = url(for: filename)
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, sourceOptions) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: bucket
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let image = UIImage(cgImage: cg)
        storeInCache(image, key: key, filename: filename)
        return image
    }

    func deleteMedia(filename: String?) {
        guard let filename = filename, !filename.isEmpty else { return }
        evictCache(for: filename)
        try? FileManager.default.removeItem(at: url(for: filename))
    }

    private func storeInCache(_ image: UIImage, key: NSString, filename: String) {
        let cost: Int
        if let cg = image.cgImage {
            cost = cg.bytesPerRow * cg.height
        } else {
            cost = Int(image.size.width * image.size.height * 4)
        }
        imageCache.setObject(image, forKey: key, cost: max(1, cost))
        cacheLock.lock()
        cachedKeysByFilename[filename, default: []].insert(key)
        cacheLock.unlock()
    }

    private func evictCache(for filename: String) {
        cacheLock.lock()
        let keys = cachedKeysByFilename.removeValue(forKey: filename) ?? []
        cacheLock.unlock()
        for key in keys {
            imageCache.removeObject(forKey: key)
        }
    }

    private func normalizedUp(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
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
