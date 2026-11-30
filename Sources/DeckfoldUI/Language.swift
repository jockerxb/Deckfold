import AppKit

/// 界面语言。用系统标准的“每个 App 的语言”（AppleLanguages），与系统设置里改是同一处。
/// 进程启动后语言就定了，所以切换要重启，这样界面和 App 名称一起变。
public enum Language: String, CaseIterable {
    case system = "", chinese = "zh-Hans", english = "en"

    /// 语言名用它自己的文字，不翻译；“跟随系统”由调用方翻译。
    public var nativeName: String? {
        switch self {
        case .system: return nil
        case .chinese: return "简体中文"
        case .english: return "English"
        }
    }

    public static func current(_ d: UserDefaults = .standard, domain: String? = Bundle.main.bundleIdentifier) -> Language {
        // 只看本 App 自己的设置：standard 会混入系统全局的语言列表
        guard let id = domain, let first = (d.persistentDomain(forName: id)?["AppleLanguages"] as? [String])?.first else { return .system }
        return first.hasPrefix("zh") ? .chinese : first.hasPrefix("en") ? .english : .system
    }

    public func save(_ d: UserDefaults = .standard) {
        if self == .system { d.removeObject(forKey: "AppleLanguages") } else { d.set([rawValue], forKey: "AppleLanguages") }
    }

    /// 等本进程退出后再打开，避免两个实例抢快捷键。
    static func relaunch() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "while kill -0 \"$1\" 2>/dev/null; do sleep 0.1; done; exec /usr/bin/open \"$2\"", "sh",
                       String(getpid()), Bundle.main.bundlePath]
        guard (try? p.run()) != nil else { return } // 起不来就不退出，下次打开时生效
        NSApp.terminate(nil)
    }
}
