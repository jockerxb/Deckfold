import Foundation

/// 新文件夹按 App Store 类别起名：先看被叠放的 App，没有类别再看拖过来的。
public enum FolderName {
    public static var fallback: String { L("未命名") }
    private static let names = [
        "business": "商务", "developer-tools": "开发者工具", "education": "教育", "entertainment": "娱乐",
        "finance": "财务", "games": "游戏", "graphics-design": "图形和设计", "healthcare-fitness": "健康健美",
        "lifestyle": "生活", "medical": "医疗", "music": "音乐", "news": "新闻", "photography": "摄影",
        "productivity": "效率", "reference": "参考资料", "social-networking": "社交", "sports": "体育",
        "travel": "旅游", "utilities": "工具", "video": "视频", "weather": "天气", "books": "图书",
    ]
    public static func suggest(target: InstalledApp?, dragged: InstalledApp?) -> String {
        for c in [target?.category, dragged?.category].compactMap({ $0 }) {
            let k = c.replacingOccurrences(of: "public.app-category.", with: "").lowercased()
            if k.hasSuffix("-games") { return L("游戏") }
            if let n = names[k] { return L(n) }
        }
        return fallback
    }
}
