import Foundation

public enum WallpaperSource: Equatable {
    case image(URL), video(URL)
    public var url: URL { switch self { case .image(let u), .video(let u): return u } }

    /// 换壁纸时系统会改写这个目录
    public static var storeDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("com.apple.wallpaper/Store")
    }

    /// 系统 API 给的是真实图片就用它。动态壁纸时 API 只返回占位图，改从壁纸配置里找素材。
    /// 找不到返回 nil：宁可退回毛玻璃，也不要显示一张不相干的图。
    public static func resolve(apiURL: URL?, displayUUID: String?,
                               support: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                                .appendingPathComponent("com.apple.wallpaper"),
                               system: URL = URL(fileURLWithPath: "/Library/Application Support/com.apple.idleassetsd")) -> WallpaperSource? {
        if let u = apiURL, u.isFileURL, u.path != "/System/Library/CoreServices/DefaultDesktop.heic",
           FileManager.default.isReadableFile(atPath: u.path) { return .image(u) }
        guard let d = try? Data(contentsOf: support.appendingPathComponent("Store/Index.plist")),
              let root = try? PropertyListSerialization.propertyList(from: d, format: nil) as? [String: Any] else { return nil }
        // 每个 Space 各设壁纸时，公开 API 无法知道当前是哪个 Space
        if let s = root["Spaces"] as? [String: Any], !s.isEmpty { return nil }
        let displays = root["Displays"] as? [String: Any]
        let entry = displayUUID.flatMap { displays?[$0] } ?? root["AllSpacesAndDisplays"] ?? root["SystemDefault"]
        guard let e = entry as? [String: Any], let desktop = (e["Desktop"] ?? e["Linked"]) as? [String: Any],
              let content = desktop["Content"] as? [String: Any],
              let choice = (content["Choices"] as? [[String: Any]])?.first,
              choice["Provider"] as? String == "com.apple.wallpaper.choice.aerials",
              let conf = choice["Configuration"] as? Data,
              let c = try? PropertyListSerialization.propertyList(from: conf, format: nil) as? [String: Any],
              let id = c["assetID"] as? String, UUID(uuidString: id) != nil else { return nil }
        var videos = [support.appendingPathComponent("aerials/videos/\(id).mov")]
        let customer = system.appendingPathComponent("Customer")
        for dir in (try? FileManager.default.contentsOfDirectory(atPath: customer.path)) ?? [] {
            videos.append(customer.appendingPathComponent("\(dir)/\(id).mov"))
        }
        if let v = videos.first(where: { FileManager.default.isReadableFile(atPath: $0.path) }) { return .video(v) }
        let snap = system.appendingPathComponent("snapshots/asset-preview-\(id).jpg")
        return FileManager.default.isReadableFile(atPath: snap.path) ? .image(snap) : nil
    }
}
