import Foundation

public struct InstalledApp: Equatable {
    public var path: String
    public var bundleID: String?
    public var name: String
    public var keys: SearchKeys
    /// 内容版本：App 更新后会变，用来刷新图标
    public var stamp: Double
    /// LSApplicationCategoryType
    public var category: String?
    /// 放进所在文件夹的时间（访达的「添加日期」），重装、覆盖安装后会变
    public var added: Double
    /// 版本号：用来区分重装和更新
    public var version: String?
    public init(path: String, bundleID: String?, name: String, aliases: [String] = [], stamp: Double = 0, category: String? = nil,
                added: Double = 0, version: String? = nil) {
        self.path = path; self.bundleID = bundleID; self.name = name; self.stamp = stamp; self.category = category
        self.added = added; self.version = version
        keys = SearchKeys(name: name, aliases: aliases)
    }
}

public enum Scanner {
    public static var defaultRoots: [String] {
        ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"]
    }

    public static func scan(roots: [String] = defaultRoots, maxDepth: Int = 3) -> [InstalledApp] {
        var seen = Set<String>(), out: [InstalledApp] = []
        let fm = FileManager.default
        func walk(_ dir: String, _ depth: Int) {
            guard let names = try? fm.contentsOfDirectory(atPath: dir) else { return }
            for n in names.sorted() where !n.hasPrefix(".") {
                let path = dir + "/" + n
                if n.hasSuffix(".app") {
                    let real = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
                    guard fm.fileExists(atPath: real), seen.insert(real).inserted else { continue }
                    out.append(read(path))
                } else if depth < maxDepth {
                    let attrs = try? fm.attributesOfItem(atPath: path) // 不跟随符号链接，避免成环
                    if attrs?[.type] as? FileAttributeType == .typeDirectory { walk(path, depth + 1) }
                }
            }
        }
        for r in roots { walk(r, 0) }
        return out
    }

    static func read(_ path: String) -> InstalledApp {
        let file = strip((path as NSString).lastPathComponent)
        // 直接读 plist：Bundle 会缓存，App 更新后拿到旧值
        var info: [String: Any] = [:]
        if let d = FileManager.default.contents(atPath: path + "/Contents/Info.plist"),
           let p = try? PropertyListSerialization.propertyList(from: d, format: nil) as? [String: Any] { info = p }
        let id = (info["CFBundleIdentifier"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        let aliases = [file, info["CFBundleName"] as? String, info["CFBundleDisplayName"] as? String].compactMap { $0 }
        return InstalledApp(path: path, bundleID: id,
                            name: strip(FileManager.default.displayName(atPath: path)), aliases: aliases,
                            stamp: max(mtime(path), mtime(path + "/Contents/Info.plist"), mtime(path + "/Contents/Resources")),
                            category: info["LSApplicationCategoryType"] as? String,
                            added: (try? URL(fileURLWithPath: path).resourceValues(forKeys: [.addedToDirectoryDateKey]))?
                                .addedToDirectoryDate?.timeIntervalSince1970 ?? 0,
                            version: [info["CFBundleShortVersionString"], info["CFBundleVersion"]].compactMap { $0 as? String }
                                .joined(separator: " ").nilIfEmpty)
    }

    private static func mtime(_ p: String) -> Double {
        ((try? FileManager.default.attributesOfItem(atPath: p)[.modificationDate]) as? Date)?.timeIntervalSince1970 ?? 0
    }
    private static func strip(_ s: String) -> String { s.hasSuffix(".app") ? String(s.dropLast(4)) : s }
}

private extension String { var nilIfEmpty: String? { isEmpty ? nil : self } }
