import AppKit

/// 阻尼弹簧位移。视图立刻到达终点，画面用“叠加式”动画补上位移差：
/// 途中再次移动时新旧动画自然叠加，不会跳动；动画由系统渲染进程执行，不占主线程。
enum Spring {
    /// 图标让位、落位：略有回弹
    static let tile = (stiffness: CGFloat(260), damping: CGFloat(25))
    /// 翻页：基本不回弹
    static let page = (stiffness: CGFloat(210), damping: CGFloat(27))

    static func move(_ v: NSView, _ p: (stiffness: CGFloat, damping: CGFloat) = tile, _ change: () -> Void) {
        guard let l = v.layer else { change(); return }
        let before = l.position
        CATransaction.begin(); CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
        let d = CGPoint(x: before.x - l.position.x, y: before.y - l.position.y)
        guard d != .zero, v.window != nil, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let a = CASpringAnimation(keyPath: "position")
        a.isAdditive = true
        a.fromValue = NSValue(point: d)
        a.toValue = NSValue(point: .zero)
        a.stiffness = p.stiffness; a.damping = p.damping; a.mass = 1
        a.duration = a.settlingDuration
        l.add(a, forKey: nil) // 不给 key，允许多个叠加
    }

    /// 围绕图标中心缩放（同样只动画面）。
    static func scale(_ v: NSView, from: CGFloat, to: CGFloat, about c: NSPoint, opacity: (Float, Float)? = nil) {
        guard let l = v.layer else { return }
        func t(_ s: CGFloat) -> CATransform3D {
            let ax = v.frame.minX + l.anchorPoint.x * v.frame.width, ay = v.frame.minY + l.anchorPoint.y * v.frame.height
            return CATransform3DScale(CATransform3DMakeTranslation((1 - s) * (c.x - ax), (1 - s) * (c.y - ay), 0), s, s, 1)
        }
        let a = CASpringAnimation(keyPath: "transform")
        a.fromValue = t(from); a.toValue = t(to)
        a.stiffness = 320; a.damping = 24
        a.duration = a.settlingDuration
        a.fillMode = .forwards; a.isRemovedOnCompletion = false
        l.add(a, forKey: "scale")
        if let o = opacity {
            let f = CABasicAnimation(keyPath: "opacity")
            f.fromValue = o.0; f.toValue = o.1; f.duration = 0.22
            f.fillMode = .forwards; f.isRemovedOnCompletion = false
            l.add(f, forKey: "fade")
        }
    }
}
