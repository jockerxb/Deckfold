import AppKit
import DeckfoldCore
import AVFoundation
import CoreImage

/// 提前做好模糊壁纸放在内存里，每块屏一张，呼出时直接用。只有壁纸或屏幕尺寸变了才重做。
public final class Wallpaper {
    private var keys: [CGDirectDisplayID: String] = [:]
    private var images: [CGDirectDisplayID: CGImage] = [:]
    private let queue = DispatchQueue(label: "deckfold.wallpaper", qos: .utility)
    public private(set) var rendered = 0    // 实际重做的次数
    public var onUpdate: (() -> Void)?

    public init() {}

    func image(for screen: NSScreen) -> CGImage? { images[Self.id(screen)] }

    private static func id(_ s: NSScreen) -> CGDirectDisplayID {
        (s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    func refresh() {
        for s in NSScreen.screens {
            let uuid = CGDisplayCreateUUIDFromDisplayID(Self.id(s))?.takeRetainedValue()
            let src = WallpaperSource.resolve(apiURL: NSWorkspace.shared.desktopImageURL(for: s),
                                              displayUUID: uuid.map { CFUUIDCreateString(nil, $0) as String })
            update(Self.id(s), src, s.frame.size)
        }
    }

    public func update(_ id: CGDirectDisplayID, _ source: WallpaperSource?, _ size: CGSize) {
        // 这些目录会触发系统的隐私授权弹窗，不为一张背景去要权限
        let home = NSHomeDirectory()
        guard let src = source,
              !["Desktop", "Documents", "Downloads"].contains(where: { src.url.path.hasPrefix("\(home)/\($0)/") }) else {
            keys[id] = nil
            if images.removeValue(forKey: id) != nil { onUpdate?() }
            return
        }
        let m = (try? FileManager.default.attributesOfItem(atPath: src.url.path)[.modificationDate]) as? Date
        let key = "\(src.url.path)|\(m?.timeIntervalSince1970 ?? 0)|\(Int(size.width))x\(Int(size.height))"
        guard keys[id] != key else { return }
        keys[id] = key
        queue.async { [weak self] in
            guard let img = Self.load(src).flatMap({ Self.render($0, size) }) else {
                // 没做成就忘掉这个 key，下次再试
                DispatchQueue.main.async { if self?.keys[id] == key { self?.keys[id] = nil; self?.images[id] = nil; self?.onUpdate?() } }
                return
            }
            DispatchQueue.main.async {
                guard let self else { return }
                self.rendered += 1
                guard self.keys[id] == key else { return } // 期间又换了壁纸
                self.images[id] = img
                self.onUpdate?()
            }
        }
    }

    public func hasImage(_ id: CGDirectDisplayID) -> Bool { images[id] != nil }

    private static func load(_ s: WallpaperSource) -> CGImage? {
        switch s {
        case .image(let url):
            guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateThumbnailAtIndex(src, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1024] as CFDictionary)
        case .video(let url):
            let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
            g.maximumSize = CGSize(width: 1024, height: 1024)
            g.appliesPreferredTrackTransform = true
            return try? g.copyCGImage(at: .zero, actualTime: nil)
        }
    }

    private static func render(_ raw: CGImage, _ size: CGSize) -> CGImage? {
        let img = CIImage(cgImage: raw)
        // 按屏幕比例居中裁切
        var r = img.extent
        let target = size.width / size.height
        if r.width / r.height > target {
            let w = r.height * target; r.origin.x += (r.width - w) / 2; r.size.width = w
        } else {
            let h = r.width / target; r.origin.y += (r.height - h) / 2; r.size.height = h
        }
        let out = img.clampedToExtent().applyingGaussianBlur(sigma: 22).cropped(to: r.integral)
        return CIContext().createCGImage(out, from: r.integral)
    }
}
