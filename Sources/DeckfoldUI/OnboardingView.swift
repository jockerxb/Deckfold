import AppKit
import DeckfoldCore

/// 第一次打开时的欢迎页，盖在启动器上：一页设好快捷键、登录时打开、四指捏合。
public final class OnboardingView: CardOverlay, LauncherOverlay {
    public struct Actions {
        public var hotKey: () -> (label: String, usable: Bool) = { ("", true) }
        public var changeHotKey = {}, done = {}
        public var startup = StartupActions()
        public init() {}
    }
    private let actions: Actions
    private let icon = NSImageView()
    private let title = NSTextField(labelWithString: L("欢迎使用 Deckfold"))
    private let keyLabel = NSTextField(labelWithString: "")
    private let keyNote = CardOverlay.note()
    private let loginNote = CardOverlay.note(L("开机后快捷键直接可用"))
    private let change = CardOverlay.link(L("更改…"))
    private let loginSwitch = NSSwitch()
    private let pinchSwitch = NSSwitch()
    private let pinchNote = CardOverlay.note(L("需关掉系统手势“App”"))
    private let settings = CardOverlay.link(L("触控板设置"))
    private let start = NSButton(title: L("开始使用"), target: nil, action: nil)

    public var titleText: String { title.stringValue }
    public var rowCount: Int { list.rows.count }
    public var hotKeyNote: String { keyNote.stringValue }

    public init(_ a: Actions) {
        actions = a
        super.init()

        icon.image = NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        title.font = .systemFont(ofSize: 22, weight: .bold); title.alignment = .center
        keyLabel.font = .systemFont(ofSize: 17, weight: .semibold) // 和“更改快捷键”弹窗里一样：只有粗体字，没有框

        change.target = self; change.action = #selector(changeTapped)
        settings.target = self; settings.action = #selector(settingsTapped)
        loginSwitch.target = self; loginSwitch.action = #selector(loginToggled)
        pinchSwitch.target = self; pinchSwitch.action = #selector(pinchToggled)
        start.target = self; start.action = #selector(startTapped)
        start.bezelStyle = .rounded; start.controlSize = .large; start.bezelColor = .controlAccentColor
        start.keyEquivalent = "\r"

        let key = CardRow("keyboard", L("打开快捷键"), note: keyNote)
        for v in [keyLabel, change] as [NSView] { key.addSubview(v) }
        let login = CardRow("power", L("登录时打开"), note: loginNote)
        login.addSubview(loginSwitch)
        var rows = [key, login]
        if a.startup.pinch() != nil {
            let p = CardRow("hand.pinch", L("四指捏合时打开"), note: pinchNote)
            for v in [pinchSwitch, settings] as [NSView] { p.addSubview(v) }
            rows.append(p)
        }
        list.rows = rows
        for v in [icon, title, start] as [NSView] { card.addSubview(v) }
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    public override func layout() {
        super.layout()
        let w: CGFloat = 500, inner = w - 48
        icon.frame = NSRect(x: (w - 80) / 2, y: 24, width: 80, height: 80)
        title.frame = NSRect(x: 24, y: 112, width: inner, height: 30)
        list.arrange(at: NSPoint(x: 24, y: 162), width: inner)
        func pin(_ v: NSView, _ x: CGFloat) { (v.superview as? CardRow)?.pin(v, right: x) }
        // 第一行：快捷键 + 更改…
        change.sizeToFit(); pin(change, inner - 14)
        keyLabel.sizeToFit(); pin(keyLabel, change.frame.minX - 10)
        keyNote.frame.size.width = keyLabel.frame.minX - 8 - 50
        for s in [loginSwitch, pinchSwitch] { s.sizeToFit(); pin(s, inner - 14) }
        (loginSwitch.superview as? CardRow)?.noteWidth(before: loginSwitch)
        // 第三行：说明后面跟「触控板设置」
        (pinchSwitch.superview as? CardRow)?.note(pinchNote, followedBy: settings, before: pinchSwitch)

        start.sizeToFit()
        start.frame.size.width = max(start.frame.width, 110)
        start.setFrameOrigin(NSPoint(x: w - 24 - start.frame.width, y: list.frame.maxY + 20))
        let h = start.frame.maxY + 20
        placeCard(width: w, height: h)
    }

    /// 快捷键、开关改过之后调用，刷新显示。
    public func refresh() {
        let k = actions.hotKey()
        keyLabel.stringValue = k.label
        keyNote.stringValue = k.usable ? L("再按一次关闭，打开后直接打字搜索") : L("这个组合被占用了，请换一个")
        keyNote.textColor = k.usable ? .secondaryLabelColor : .systemRed
        loginSwitch.state = actions.startup.loginItem() ? .on : .off
        pinchSwitch.state = actions.startup.pinch() == true ? .on : .off
        needsLayout = true
    }

    public func finish() { actions.done() }
    @objc private func startTapped() { finish() }
    @objc private func changeTapped() { actions.changeHotKey() }
    @objc private func settingsTapped() { actions.startup.openTrackpadSettings() }
    @objc private func loginToggled() { actions.startup.setLoginItem(loginSwitch.state == .on); refresh() }
    @objc private func pinchToggled() { actions.startup.setPinch(pinchSwitch.state == .on); refresh() }
}
