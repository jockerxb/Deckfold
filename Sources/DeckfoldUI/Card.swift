import AppKit

/// 盖在启动器上的卡片（欢迎页、设置）共用的部分：压暗的背景、毛玻璃卡片、圆角列表。
/// 子类往 `card` 里加标题和按钮，往 `list.rows` 里放行，在 `layout()` 里排好后调用 `placeCard`。
public class CardOverlay: NSView {
    let card = Glass()
    let list = CardList()
    private let tint = CardTint()

    final class Glass: NSVisualEffectView { override var isFlipped: Bool { true } }

    public override var isFlipped: Bool { true }

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer!.backgroundColor = NSColor.black.withAlphaComponent(0.45).cgColor
        // 和系统弹窗一样：毛玻璃，跟随系统的浅色/深色（启动器本身固定深色）
        card.appearance = NSApp.effectiveAppearance
        card.material = .popover
        card.blendingMode = .withinWindow
        card.state = .active
        card.wantsLayer = true
        card.layer!.cornerRadius = 22
        card.layer!.masksToBounds = true
        card.addSubview(tint)
        card.addSubview(list)
        addSubview(card)
    }
    required init?(coder: NSCoder) { fatalError() }

    /// 卡片居中，再上色。动态颜色要按卡片的外观取值，不是 App 的外观。
    func placeCard(width w: CGFloat, height h: CGFloat) {
        card.frame = NSRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h).integral
        tint.frame = card.bounds
        card.effectiveAppearance.performAsCurrentDrawingAppearance {
            tint.paint()
            list.paint()
        }
    }

    /// 只有按钮和开关自己接收点击，其余归启动器（并被忽略）。
    public func control(at p: NSPoint) -> NSView? {
        let hit = card.hitTest(convert(p, from: superview))
        return hit is NSButton || hit is NSSwitch ? hit : nil
    }

    static func link(_ t: String, size: CGFloat = 13) -> NSButton {
        let b = NSButton(title: t, target: nil, action: nil)
        b.isBordered = false
        b.font = .systemFont(ofSize: size)
        b.contentTintColor = .linkColor
        return b
    }
    /// 行里的灰色说明
    static func note(_ s: String = "") -> NSTextField {
        let l = NSTextField(labelWithString: s)
        l.font = .systemFont(ofSize: 12); l.textColor = .secondaryLabelColor
        l.lineBreakMode = .byTruncatingTail
        return l
    }
}

/// 欢迎页和设置里都有的：登录时打开、四指捏合、触控板设置
public struct StartupActions {
    public var loginItem: () -> Bool = { false }
    public var setLoginItem: (Bool) -> Void = { _ in }
    public var pinch: () -> Bool? = { nil }   // nil：触控板接口不可用，不显示这一行
    public var setPinch: (Bool) -> Void = { _ in }
    public var openTrackpadSettings = {}
    public init() {}
}

/// 圆角列表：从上往下排行，行间画分隔线。
final class CardList: FlippedView {
    var rows: [CardRow] = [] {
        didSet { oldValue.forEach { $0.removeFromSuperview() }; rows.forEach(addSubview) }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer!.cornerRadius = 12
        layer!.borderWidth = 1
    }
    required init?(coder: NSCoder) { fatalError() }

    /// 有说明的行 58 高，没有说明的 46。排完后列表的高度就是所有行的总高。
    func arrange(at origin: NSPoint, width: CGFloat) {
        var y: CGFloat = 0
        for (i, r) in rows.enumerated() {
            let h: CGFloat = r.hasNote ? 58 : 46
            r.frame = NSRect(x: 0, y: y, width: width, height: h)
            r.arrange(separator: i > 0)
            y += h
        }
        frame = NSRect(x: origin.x, y: origin.y, width: width, height: y)
    }

    /// 在 performAsCurrentDrawingAppearance 里调用
    func paint() {
        layer!.backgroundColor = NSColor.labelColor.withAlphaComponent(0.04).cgColor
        layer!.borderColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor
        for r in rows { r.separator?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor }
    }
}

/// 一行：左边图标，中间名称（和一行说明），右边的控件由调用方加，用 `pin` 摆到右边。
final class CardRow: FlippedView {
    let note: NSTextField?
    private let img: NSImageView
    private let name: NSTextField
    fileprivate var separator: CALayer?

    init(_ symbol: String, _ title: String, note: NSTextField? = nil) {
        self.note = note
        img = NSImageView(image: NSImage(systemSymbolName: symbol, accessibilityDescription: nil) ?? NSImage())
        img.symbolConfiguration = .init(pointSize: 17, weight: .regular)
        img.contentTintColor = .secondaryLabelColor
        name = NSTextField(labelWithString: title)
        name.font = .systemFont(ofSize: 14)
        super.init(frame: .zero)
        for v in [img, name, note].compactMap({ $0 }) as [NSView] { addSubview(v) }
        note?.frame = NSRect(x: 50, y: 31, width: 200, height: 16)
    }
    required init?(coder: NSCoder) { fatalError() }

    /// 说明是空的就当没有（如触发角只在和系统冲突时才有说明）
    var hasNote: Bool { note.map { !$0.attributedStringValue.string.isEmpty } ?? false }

    fileprivate func arrange(separator line: Bool) {
        let h = frame.height
        img.frame = NSRect(x: 14, y: (h - 24) / 2, width: 24, height: 24)
        name.frame = NSRect(x: 50, y: hasNote ? 10 : (h - 18) / 2, width: 220, height: 18)
        note?.isHidden = !hasNote
        if line, separator == nil {
            wantsLayer = true
            let l = CALayer()
            layer!.addSublayer(l)
            separator = l
        }
        separator?.frame = CGRect(x: 14, y: 0, width: frame.width - 28, height: 1)
    }

    /// 控件右边缘对齐到 x，按看得见的部分（alignment rect）上下居中：下拉框的 frame 下方多留了阴影，直接按 frame 居中会偏上。
    func pin(_ v: NSView, right x: CGFloat) {
        v.setFrameOrigin(NSPoint(x: x - v.frame.width, y: 0))
        let a = v.alignmentRect(forFrame: v.frame)
        v.setFrameOrigin(NSPoint(x: x - v.frame.width, y: (frame.height - a.height) / 2 - (a.minY - v.frame.minY)))
    }
    /// 右边控件左侧的位置（说明不能超过它）
    func noteWidth(before control: NSView) { note?.frame.size.width = control.frame.minX - 8 - 50 }
    /// 说明后面紧跟一个链接（如「触控板设置」），放不下时截断说明。
    func note(_ n: NSTextField, followedBy link: NSButton, before control: NSView) {
        n.sizeToFit(); link.sizeToFit()
        n.frame = NSRect(x: 50, y: 31, width: min(n.frame.width, control.frame.minX - 8 - 50 - link.frame.width - 2), height: 16)
        link.setFrameOrigin(NSPoint(x: n.frame.maxX + 2, y: 31 + (16 - link.frame.height) / 2))
    }
}

/// 毛玻璃上叠一层不透明的窗口底色：卡片后面有压暗遮罩，不叠的话毛玻璃会被带成灰色。
final class CardTint: NSView {
    override init(frame: NSRect) { super.init(frame: frame); wantsLayer = true; autoresizingMask = [.width, .height] }
    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
    /// 在 performAsCurrentDrawingAppearance 里调用
    func paint() { layer!.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(1).cgColor }
}
