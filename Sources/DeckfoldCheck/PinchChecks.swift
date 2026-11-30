import Foundation
import DeckfoldCore

/// 幅度取自实测数据（BACKLOG 记录的 2026-11-29 试验）。
func pinchChecks() {
    /// 一次手势：n 指落下，间距在 frames 帧内变到 ratio 倍，同时平移。
    func frames(_ ratio: Double, fingers n: Int = 4, move: (Double, Double) = (0, 0), count: Int = 16) -> [[(x: Double, y: Double)]] {
        let shape: [(Double, Double)] = [(-0.3, -0.2), (-0.12, 0.18), (0.08, 0.22), (0.26, 0.1), (0.34, -0.05)]
        return (0...count).map { i in
            let t = Double(i) / Double(count), s = 1 + (ratio - 1) * t
            return (0..<n).map { (x: 0.8 + shape[$0].0 * s + move.0 * t, y: 0.5 + shape[$0].1 * s + move.1 * t) }
        }
    }
    func run(_ f: [[(x: Double, y: Double)]], _ r: inout PinchRecognizer) -> [PinchRecognizer.Gesture] { f.compactMap { r.feed($0) } }
    func once(_ f: [[(x: Double, y: Double)]]) -> [PinchRecognizer.Gesture] { var r = PinchRecognizer(); return run(f, &r) }

    for v in [0.57, 0.58, 0.61, 0.62, 0.64, 0.65, 0.67, 0.68, 0.69, 0.70] { check(once(frames(v, move: (-0.06, -0.08))) == [.pinch], "捏合 \(v)") }
    for v in [1.41, 1.49, 1.51, 1.54, 1.55, 1.57, 1.59, 1.63, 1.71, 1.84] { check(once(frames(v, move: (0.14, 0.11))) == [.spread], "张开 \(v)") }
    for (v, m) in [(0.98, (0.22, 0.01)), (0.95, (-0.19, -0.01)), (1.05, (0.23, 0.03)), (0.94, (-0.20, -0.01)), (0.88, (0.0, -0.04)),
                   (1.26, (0.05, 0.12)), (0.92, (0.0, -0.06)), (1.27, (0.04, 0.14)), (0.96, (0.0, -0.03))] {
        check(once(frames(v, move: m)).isEmpty, "四指滑动不误认 \(v)")
    }
    check(once(frames(0.4, fingers: 2)).isEmpty && once(frames(2, fingers: 2)).isEmpty, "两指缩放不触发")
    check(once(frames(0.4, fingers: 3)).isEmpty, "三指不触发")
    check(once(frames(0.6, fingers: 5)) == [.pinch], "五指也算")
    // 一次手势只触发一次：捏合后不抬手再张开
    var r = PinchRecognizer()
    check(run(frames(0.6) + frames(0.6).reversed() + frames(1.8), &r) == [.pinch], "不抬手只触发一次")
    // 抬手过程：4→3→2 指不解锁，全部抬起后才能再触发
    check(run([Array(frames(1)[0].prefix(3)), Array(frames(1)[0].prefix(2))] + frames(0.6), &r).isEmpty, "没抬完不再触发")
    _ = r.feed([])
    check(run(frames(1.6), &r) == [.spread], "抬手后可再触发")
    // 手指陆续落下：3 指 → 4 指 → 5 指，不因形状变化误触
    var q = PinchRecognizer()
    let five = frames(1, fingers: 5)[0]
    check(run([Array(five.prefix(2)), Array(five.prefix(3)), Array(five.prefix(4)), five, five, Array(five.prefix(4)), Array(five.prefix(3)), []], &q).isEmpty, "陆续落下、抬起不误触")
    // 手指数变化后重新起算
    var p = PinchRecognizer()
    check(run([Array(five.prefix(4))] + frames(0.6, fingers: 5), &p) == [.pinch], "落下第五指后仍能识别")
    check(once([Array(repeating: (x: 0.5, y: 0.5), count: 4), Array(repeating: (x: 0.5, y: 0.5), count: 4)]) == [], "坐标重合不出错")
}
