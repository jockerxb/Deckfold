import Foundation

/// 从逐帧的手指位置识别四指（及以上）捏合与张开。每块触控板一个实例。
///
/// 界线来自 2026-11-29 的实测：捏合缩到 57%–70%，张开扩到 141%–184%；
/// 四指滑动最小 88%、最大 127%。
public struct PinchRecognizer {
    public enum Gesture { case pinch, spread }
    public static let pinchBelow = 0.75, spreadAbove = 1.35

    private var fingers = 0
    private var base = 0.0
    private var locked = false

    public init() {}

    /// points：正接触触控板的手指，坐标需换算成等比。
    public mutating func feed(_ points: [(x: Double, y: Double)]) -> Gesture? {
        let n = points.count
        if n < 4 {
            fingers = 0
            if n <= 1 { locked = false } // 手指抬起后才能触发下一次
            return nil
        }
        if locked { return nil }
        let cx = points.reduce(0) { $0 + $1.x } / Double(n), cy = points.reduce(0) { $0 + $1.y } / Double(n)
        let d = points.reduce(0) { $0 + hypot($1.x - cx, $1.y - cy) } / Double(n)
        if n != fingers { fingers = n; base = d; return nil } // 手指数变了重新起算
        guard base > 0.03 else { base = d; return nil }       // 起始间距小得不合理，不拿来算比例
        let r = d / base
        guard r < Self.pinchBelow || r > Self.spreadAbove else { return nil }
        locked = true
        return r < 1 ? .pinch : .spread
    }
}
