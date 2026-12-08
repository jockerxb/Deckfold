import Foundation

/// 找 App 装在系统里的后台服务（LaunchDaemons / LaunchAgents）。
/// 只认指向 App 内部的、或声明属于这个 App 的，不按厂商前缀猜，免得误报。
public enum BackgroundServices {
    public static var defaultDirs: [String] {
        ["/Library/LaunchDaemons", "/Library/LaunchAgents", NSHomeDirectory() + "/Library/LaunchAgents"]
    }

    /// 返回服务的 Label。
    public static func find(appPath: String, bundleID: String?, dirs: [String] = defaultDirs) -> [String] {
        let inside = URL(fileURLWithPath: appPath).standardizedFileURL.path + "/"
        var out: [String] = []
        for dir in dirs {
            for f in ((try? FileManager.default.contentsOfDirectory(atPath: dir)) ?? []).sorted() where f.hasSuffix(".plist") {
                guard let d = FileManager.default.contents(atPath: dir + "/" + f),
                      let p = try? PropertyListSerialization.propertyList(from: d, format: nil) as? [String: Any] else { continue }
                var paths = (p["ProgramArguments"] as? [String]) ?? []
                for k in ["Program", "WorkingDirectory", "BundleProgram"] { if let s = p[k] as? String { paths.append(s) } }
                let owned = paths.contains { $0.hasPrefix(inside) }
                    || (bundleID.map { ((p["AssociatedBundleIdentifiers"] as? [String]) ?? []).contains($0) } ?? false)
                if owned { out.append((p["Label"] as? String) ?? String(f.dropLast(6))) }
            }
        }
        return out
    }
}
