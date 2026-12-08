import AppKit
import DeckfoldCore

/// 第一次打开时的欢迎页，盖在启动器上：一页设好快捷键、登录时打开、四指捏合。
public final class OnboardingView: NSView, LauncherOverlay {
    public struct Actions {
        public var hotKey: () -> (label: String, usable: Bool) = { ("", true) }
        public var changeHotKey = {}, openTrackpadSettings = {}, done = {}
        public var loginItem: () -> Bool = { false }
        public var setLoginItem: (Bool) -> Void = { _ in }
        public var pinch: () -> Bool? = { nil }   // nil：触控板接口不可用，不显示这一项
        public var setPinch: (Bool) -> Void = { _ in }
        public init() {}
    }
    private final class Flipped: NSView { override var isFlipped: Bool { true } }
    private final class Glass: NSVisualEffectView { override var isFlipped: Bool { true } }

    private let actions: Actions
    private let card = Glass(), list = Flipped(), tint = CardTint()
    private let icon = NSImageView()
    private let title = NSTextField(labelWithString: L("欢迎使用 Deckfold"))
    private let keyLabel = NSTextField(labelWithString: "")
    private let keyNote = NSTextField(labelWithString: "")
    private let loginNote = NSTextField(labelWithString: L("开机后快捷键直接可用"))
    private let change = OnboardingView.link(L("更改…"))
    private let loginSwitch = NSSwitch()
    private let pinchSwitch = NSSwitch()
    private let pinchNote = NSTextField(labelWithString: L("需关掉系统手势“App”"))
    private let settings = OnboardingView.link(L("触控板设置"))
    private let start = NSButton(title: L("开始使用"), target: nil, action: nil)
    private var rows: [NSView] = []
    private var separators: [CALayer] = []

    public override var isFlipped: Bool { true }
    public var titleText: String { title.stringValue }
    public var rowCount: Int { rows.count }
    public var hotKeyNote: String { keyNote.stringValue }

    public init(_ a: Actions) {
        actions = a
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
        list.wantsLayer = true
        list.layer!.cornerRadius = 12
        list.layer!.borderWidth = 1

        icon.image = NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        title.font = .systemFont(ofSize: 22, weight: .bold); title.alignment = .center
        keyLabel.font = .systemFont(ofSize: 17, weight: .semibold) // 和“更改快捷键”弹窗里一样：只有粗体字，没有框
        for n in [keyNote, loginNote, pinchNote] { n.font = .systemFont(ofSize: 12); n.textColor = .secondaryLabelColor }

        change.target = self; change.action = #selector(changeTapped)
        settings.target = self; settings.action = #selector(settingsTapped)
        loginSwitch.target = self; loginSwitch.action = #selector(loginToggled)
        pinchSwitch.target = self; pinchSwitch.action = #selector(pinchToggled)
        start.target = self; start.action = #selector(startTapped)
        start.bezelStyle = .rounded; start.controlSize = .large; start.bezelColor = .controlAccentColor
        start.keyEquivalent = "\r"

        let key = row("keyboard", L("打开快捷键"), note: keyNote)
        for v in [keyLabel, change] as [NSView] { key.addSubview(v) }
        let login = row("power", L("登录时打开"), note: loginNote)
        login.addSubview(loginSwitch)
        rows = [key, login]
        if a.pinch() != nil {
            let p = row("hand.pinch", L("四指捏合时打开"), note: pinchNote)
            for v in [pinchSwitch, settings] as [NSView] { p.addSubview(v) }
            rows.append(p)
        }
        for r in rows { list.addSubview(r) }
        for v in [icon, title, list, start] as [NSView] { card.addSubview(v) }
        addSubview(card)
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    private static func link(_ t: String) -> NSButton {
        let b = NSButton(title: t, target: nil, action: nil)
        b.isBordered = false
        b.font = .systemFont(ofSize: 13)
        b.contentTintColor = .linkColor
        return b
    }
    /// 一行：左边图标，中间名称和说明，右边的控件由调用方加。
    private func row(_ symbol: String, _ name: String, note: NSTextField) -> NSView {
        let r = Flipped()
        let img = NSImageView(image: NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
                              ?? NSImage(systemSymbolName: "hand.raised", accessibilityDescription: nil)!)
        img.symbolConfiguration = .init(pointSize: 17, weight: .regular)
        img.contentTintColor = .secondaryLabelColor
        img.frame = NSRect(x: 14, y: 17, width: 24, height: 24)
        let n = NSTextField(labelWithString: name)
        n.font = .systemFont(ofSize: 14)
        n.frame = NSRect(x: 50, y: 10, width: 220, height: 18)
        note.frame.origin = NSPoint(x: 50, y: 31)
        note.lineBreakMode = .byTruncatingTail
        for v in [img, n, note] as [NSView] { r.addSubview(v) }
        return r
    }

    public override func layout() {
        super.layout()
        let w: CGFloat = 500, inner = w - 48, rowH: CGFloat = 58
        icon.frame = NSRect(x: (w - 80) / 2, y: 24, width: 80, height: 80)
        title.frame = NSRect(x: 24, y: 112, width: inner, height: 30)
        list.frame = NSRect(x: 24, y: 162, width: inner, height: rowH * CGFloat(rows.count))
        for (i, r) in rows.enumerated() {
            r.frame = NSRect(x: 0, y: rowH * CGFloat(i), width: inner, height: rowH)
            // 行间分隔线
            if i > 0, r.layer == nil {
                r.wantsLayer = true
                let line = CALayer()
                line.frame = CGRect(x: 14, y: 0, width: inner - 28, height: 1)
                r.layer!.addSublayer(line)
                separators.append(line)
            }
        }
        // 第一行：快捷键 + 更改…
        change.sizeToFit()
        change.setFrameOrigin(NSPoint(x: inner - 14 - change.frame.width, y: (rowH - change.frame.height) / 2))
        keyLabel.sizeToFit()
        keyLabel.setFrameOrigin(NSPoint(x: change.frame.minX - 10 - keyLabel.frame.width, y: (rowH - keyLabel.frame.height) / 2))
        // 动态颜色要按卡片的外观取值
        card.effectiveAppearance.performAsCurrentDrawingAppearance {
            tint.paint()
            list.layer!.backgroundColor = NSColor.labelColor.withAlphaComponent(0.04).cgColor
            list.layer!.borderColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor
            for l in separators { l.backgroundColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor }
        }
        keyNote.frame.size = NSSize(width: keyLabel.frame.minX - 8 - 50, height: 16)
        // 开关
        for s in [loginSwitch, pinchSwitch] {
            s.sizeToFit()
            s.setFrameOrigin(NSPoint(x: inner - 14 - s.frame.width, y: (rowH - s.frame.height) / 2))
        }
        loginNote.frame.size = NSSize(width: loginSwitch.frame.minX - 8 - 50, height: 16)
        // 第三行：说明后面跟「触控板设置」
        pinchNote.sizeToFit()
        settings.sizeToFit()
        let room = pinchSwitch.frame.minX - 8 - 50 - settings.frame.width - 2
        pinchNote.frame = NSRect(x: 50, y: 31, width: min(pinchNote.frame.width, room), height: 16)
        settings.setFrameOrigin(NSPoint(x: pinchNote.frame.maxX + 2, y: 31 + (16 - settings.frame.height) / 2))

        start.sizeToFit()
        start.frame.size.width = max(start.frame.width, 110)
        start.setFrameOrigin(NSPoint(x: w - 24 - start.frame.width, y: list.frame.maxY + 20))
        let h = start.frame.maxY + 20
        card.frame = NSRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h).integral
    }

    /// 快捷键、开关改过之后调用，刷新显示。
    public func refresh() {
        let k = actions.hotKey()
        keyLabel.stringValue = k.label
        keyNote.stringValue = k.usable ? L("再按一次关闭，打开后直接打字搜索") : L("这个组合被占用了，请换一个")
        keyNote.textColor = k.usable ? .secondaryLabelColor : .systemRed
        loginSwitch.state = actions.loginItem() ? .on : .off
        pinchSwitch.state = actions.pinch() == true ? .on : .off
        needsLayout = true
    }

    public func finish() { actions.done() }
    @objc private func startTapped() { finish() }
    @objc private func changeTapped() { actions.changeHotKey() }
    @objc private func settingsTapped() { actions.openTrackpadSettings() }
    @objc private func loginToggled() { actions.setLoginItem(loginSwitch.state == .on); refresh() }
    @objc private func pinchToggled() { actions.setPinch(pinchSwitch.state == .on); refresh() }
    /// 只有按钮和开关自己接收点击，其余归启动器（并被忽略）。
    public func control(at p: NSPoint) -> NSView? {
        let hit = card.hitTest(convert(p, from: superview))
        return hit is NSButton || hit is NSSwitch ? hit : nil
    }
}
