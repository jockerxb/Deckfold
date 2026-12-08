import Foundation
import CoreGraphics

/// 触发角：鼠标移到屏幕角落时打开或关闭启动器。只判断位置，监听鼠标在界面层。
public enum HotCorner: String, CaseIterable {
    case off, topLeft, topRight, bottomLeft, bottomRight

    public static let key = "hotCorner" // UserDefaults，默认关闭

    public static var saved: HotCorner {
        UserDefaults.standard.string(forKey: key).flatMap(HotCorner.init(rawValue:)) ?? .off
    }
    public func save() { UserDefaults.standard.set(rawValue, forKey: Self.key) }

    public var title: String {
        switch self {
        case .off: return L("关闭")
        case .topLeft: return L("左上角")
        case .topRight: return L("右上角")
        case .bottomLeft: return L("左下角")
        case .bottomRight: return L("右下角")
        }
    }

    /// 点落在屏幕 `frame`（左下为原点）的哪个角。`size` 是角的边长。
    public static func corner(at p: CGPoint, in frame: CGRect, size: CGFloat = 3) -> HotCorner {
        let left = p.x < frame.minX + size, right = p.x > frame.maxX - size
        let bottom = p.y < frame.minY + size, top = p.y > frame.maxY - size
        switch (left, right, top, bottom) {
        case (true, _, true, _): return .topLeft
        case (_, true, true, _): return .topRight
        case (true, _, _, true): return .bottomLeft
        case (_, true, _, true): return .bottomRight
        default: return .off
        }
    }

    /// 系统「触发角」（程序坞设置）是否也占了这个角。0、1 表示没设。
    public func takenBySystem(_ dock: UserDefaults? = UserDefaults(suiteName: "com.apple.dock")) -> Bool {
        let k: String
        switch self {
        case .off: return false
        case .topLeft: k = "wvous-tl-corner"
        case .topRight: k = "wvous-tr-corner"
        case .bottomLeft: k = "wvous-bl-corner"
        case .bottomRight: k = "wvous-br-corner"
        }
        return (dock?.integer(forKey: k) ?? 0) > 1
    }
}
