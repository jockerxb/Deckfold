import AppKit

final class IconCache {
    static let shared = IconCache()
    private let cache = NSCache<NSString, CGImage>()
    private let queue = DispatchQueue(label: "deckfold.icons", qos: .userInitiated)

    /// 已缓存则立即返回；否则后台载入后在主线程回调。
    func icon(_ path: String, stamp: Double, _ done: @escaping (CGImage) -> Void) -> CGImage? {
        let key = "\(path)|\(stamp)" as NSString
        if let c = cache.object(forKey: key) { return c }
        queue.async { [cache] in
            guard let img = Self.render(path) else { return }
            cache.setObject(img, forKey: key)
            DispatchQueue.main.async { done(img) }
        }
        return nil
    }

    private static func render(_ path: String) -> CGImage? {
        autoreleasepool {
            let px = 256
            guard let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpace(name: CGColorSpace.displayP3)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            let g = NSGraphicsContext(cgContext: ctx, flipped: false)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = g
            g.imageInterpolation = .high
            NSWorkspace.shared.icon(forFile: path).draw(in: NSRect(x: 0, y: 0, width: px, height: px))
            NSGraphicsContext.restoreGraphicsState()
            return ctx.makeImage()
        }
    }
}
