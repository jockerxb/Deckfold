import AppKit
import DeckfoldCore

/// 第一次打开时的三步引导，盖在启动器上。
public final class OnboardingView: NSView {
    public struct Actions {
        public var hotKey: () -> (label: String, usable: Bool) = { ("", true) }
        public var changeHotKey = {}, revealApp = {}, openTrackpadSettings = {}, done = {}
        public var pinch: () -> Bool? = { nil }   // nil：触控板接口不可用，跳过这一步
        public var setPinch: (Bool) -> Void = { _ in }
        public init() {}
    }
    private let actions: Actions
    public private(set) var step = 0
    private let card = NSView()
    private let title = NSTextField(labelWithString: "")
    private let body = NSTextField(wrappingLabelWithString: "")
    private let count = NSTextField(labelWithString: "")
    private let check = NSButton(checkboxWithTitle: "", target: nil, action: nil)
    private let extra = NSButton(title: "", target: nil, action: nil)
    private let skip = NSButton(title: "", target: nil, action: nil)
    private let next = NSButton(title: "", target: nil, action: nil)

    public override var isFlipped: Bool { true }
    public var stepCount: Int { actions.pinch() == nil ? 2 : 3 }

    public init(_ a: Actions) {
        actions = a
        super.init(frame: .zero)
        wantsLayer = true
        layer!.backgroundColor = NSColor.black.withAlphaComponent(0.45).cgColor
        card.wantsLayer = true
        card.layer!.backgroundColor = NSColor(white: 0.13, alpha: 0.97).cgColor
        card.layer!.cornerRadius = 22
        title.font = .systemFont(ofSize: 24, weight: .bold)
        body.font = .systemFont(ofSize: 15)
        count.font = .systemFont(ofSize: 12); count.textColor = .secondaryLabelColor
        for (b, s) in [(check, #selector(toggled)), (extra, #selector(extraTapped)), (skip, #selector(skipTapped)), (next, #selector(nextTapped))] {
            b.target = self; b.action = s; b.controlSize = .large
        }
        for b in [extra, skip, next] { b.bezelStyle = .rounded }
        next.bezelColor = .controlAccentColor
        for v in [title, body, count, check, extra, skip, next] as [NSView] { card.addSubview(v) }
        addSubview(card)
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    public override func layout() {
        super.layout()
        let w: CGFloat = 540, h: CGFloat = 300
        card.frame = NSRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h).integral
        // card 不翻转：y 从下往上
        title.frame = NSRect(x: 32, y: h - 68, width: w - 64, height: 34)
        body.frame = NSRect(x: 32, y: 118, width: w - 64, height: h - 68 - 118 - 8)
        check.frame = NSRect(x: 32, y: 82, width: 210, height: 28)
        extra.sizeToFit()
        extra.setFrameOrigin(NSPoint(x: check.isHidden ? 28 : w - 32 - extra.frame.width, y: 80))
        count.frame = NSRect(x: 32, y: 28, width: 60, height: 18)
        next.sizeToFit(); skip.sizeToFit()
        next.setFrameOrigin(NSPoint(x: w - 28 - next.frame.width, y: 20))
        skip.setFrameOrigin(NSPoint(x: next.frame.minX - 8 - skip.frame.width, y: 20))
    }

    /// 快捷键改过之后也要调用，刷新文字。
    public func refresh() {
        check.isHidden = true
        switch step {
        case 0:
            let k = actions.hotKey()
            title.stringValue = L("按 %@ 随时打开", k.label)
            body.stringValue = k.usable ? L("再按一次关闭。打开后直接打字就能搜索，支持中文、拼音和首字母。")
                : L("这个组合被占用了，请换一个。")
            extra.title = L("更改快捷键…")
        case 1:
            title.stringValue = L("放进程序坞")
            body.stringValue = L("把 Deckfold 拖进程序坞，点一下就能打开。再右键它的图标，在“选项”里勾上“登录时打开”，重启后快捷键也能用。")
            extra.title = L("在访达中显示 Deckfold")
        default:
            title.stringValue = L("四指捏合打开")
            body.stringValue = L("捏合打开，张开关闭。勾选后，请在“系统设置 → 触控板 → 更多手势”里关掉“App”，否则系统的也会同时弹出。以后可以在右上角“⋯”里更改。")
            check.isHidden = false
            check.title = L("四指捏合打开")
            check.state = actions.pinch() == true ? .on : .off
            extra.title = L("打开触控板设置")
        }
        count.stringValue = "\(step + 1) / \(stepCount)"
        skip.title = L("跳过")
        next.title = step == stepCount - 1 ? L("开始使用") : L("继续")
        skip.isHidden = step == stepCount - 1
        needsLayout = true
    }

    public var titleText: String { title.stringValue }
    public func advance() {
        if step >= stepCount - 1 { actions.done() } else { step += 1; refresh() }
    }
    public func finish() { actions.done() }
    @objc private func nextTapped() { advance() }
    @objc private func skipTapped() { finish() }
    @objc private func toggled() { actions.setPinch(check.state == .on) }
    @objc private func extraTapped() {
        switch step {
        case 0: actions.changeHotKey()
        case 1: actions.revealApp()
        default: actions.openTrackpadSettings()
        }
    }
    /// 只有按钮自己接收点击，其余归启动器（并被忽略）。
    func control(at p: NSPoint) -> NSView? {
        let hit = card.hitTest(convert(p, from: superview))
        return hit is NSButton ? hit : nil
    }
}
