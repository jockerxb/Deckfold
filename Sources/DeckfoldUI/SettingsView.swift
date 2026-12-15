import AppKit
import DeckfoldCore

/// 「⋯ → 设置…」：盖在启动器上的卡片，样式和欢迎页一致。
public final class SettingsView: CardOverlay, LauncherOverlay {
    public struct Actions {
        public var hotKey: () -> String = { "" }
        public var changeHotKey = {}, openGitHub = {}, done = {}
        public var language: () -> Language = { .system }
        public var setLanguage: (Language) -> Void = { _ in }
        public var iconShown: () -> Bool = { false }
        public var setIconShown: (Bool) -> Void = { _ in }
        public var startup = StartupActions()
        public var hotCorner: () -> HotCorner = { .off }
        public var setHotCorner: (HotCorner) -> Void = { _ in }
        public var version = ""
        public var checkUpdate: (@escaping (UpdateCheck.Result) -> Void) -> Void = { _ in }
        public var openPage: (URL) -> Void = { _ in }
        public init() {}
    }

    private let actions: Actions
    private let icon = NSImageView()
    private let title = NSTextField(labelWithString: L("设置"))
    private let keyLabel = NSTextField(labelWithString: "")
    private let change = CardOverlay.link(L("更改…"))
    private let languagePopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let iconSwitch = NSSwitch()
    private let loginSwitch = NSSwitch()
    private let pinchSwitch = NSSwitch()
    private let pinchNote = CardOverlay.note(L("需关掉系统手势“App”"))
    private let trackpad = CardOverlay.link(L("触控板设置"), size: 12)
    private let cornerPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let cornerNote = CardOverlay.note()
    private let updateNote = CardOverlay.note()
    private let updateButton = CardOverlay.link(L("检查更新"), size: 12) // 标题下面，跟在版本号后面
    private let github = CardOverlay.link(L("GitHub 主页"))
    private let doneButton = NSButton(title: L("完成"), target: nil, action: nil)
    private var newerPage: URL?
    public private(set) var updateState = ""

    public var titleText: String { title.stringValue }
    public var updateText: String { updateNote.stringValue.replacingOccurrences(of: "\u{FFFC} ", with: "") }
    public var cornerText: String { cornerNote.stringValue.replacingOccurrences(of: "\u{FFFC} ", with: "") }
    public var updateButtonTitle: String { updateButton.title }

    public init(_ a: Actions) {
        actions = a
        super.init()

        icon.image = NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        title.font = .systemFont(ofSize: 20, weight: .bold)
        updateNote.stringValue = a.version.isEmpty ? L("开发版") : "Deckfold \(a.version)"
        keyLabel.font = .systemFont(ofSize: 17, weight: .semibold)

        for l in Language.allCases { languagePopup.addItem(withTitle: l.nativeName ?? L("跟随系统")) }
        languagePopup.controlSize = .regular
        for c in HotCorner.allCases { cornerPopup.addItem(withTitle: c.title) }
        cornerPopup.target = self; cornerPopup.action = #selector(cornerPicked)
        change.target = self; change.action = #selector(changeTapped)
        languagePopup.target = self; languagePopup.action = #selector(languagePicked)
        iconSwitch.target = self; iconSwitch.action = #selector(iconToggled)
        loginSwitch.target = self; loginSwitch.action = #selector(loginToggled)
        pinchSwitch.target = self; pinchSwitch.action = #selector(pinchToggled)
        trackpad.target = self; trackpad.action = #selector(trackpadTapped)
        updateButton.target = self; updateButton.action = #selector(updateTapped)
        github.target = self; github.action = #selector(githubTapped)
        doneButton.target = self; doneButton.action = #selector(doneTapped)
        doneButton.bezelStyle = .rounded; doneButton.controlSize = .large; doneButton.bezelColor = .controlAccentColor
        doneButton.keyEquivalent = "\r"

        let key = CardRow("keyboard", L("打开快捷键"))
        for v in [keyLabel, change] as [NSView] { key.addSubview(v) }
        let lang = CardRow("globe", L("语言"), note: CardOverlay.note(L("切换后会重新打开 Deckfold")))
        lang.addSubview(languagePopup)
        let corner = CardRow("rectangle.inset.topright.filled", L("触发角"), note: cornerNote)
        corner.addSubview(cornerPopup)
        let login = CardRow("power", L("登录时打开"))
        login.addSubview(loginSwitch)
        let bar = CardRow("menubar.rectangle", L("菜单栏显示图标"))
        bar.addSubview(iconSwitch)
        var rows = [key, lang, corner]
        if a.startup.pinch() != nil {
            let p = CardRow("hand.pinch", L("四指捏合时打开"), note: pinchNote)
            for v in [pinchSwitch, trackpad] as [NSView] { p.addSubview(v) }
            rows.append(p)
        }
        list.rows = rows + [login, bar]
        for v in [icon, title, updateNote, updateButton, github, doneButton] as [NSView] { card.addSubview(v) }
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    /// 状态说明：彩色小图标 + 灰字。文字本身不上色，压在毛玻璃上也看得清。
    private static func withSymbol(_ name: String, _ color: NSColor, _ text: String) -> NSAttributedString {
        let font = NSFont.systemFont(ofSize: 12)
        let out = NSMutableAttributedString()
        if let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 11, weight: .semibold).applying(.init(paletteColors: [.white, color]))) { // 符号白色，圆底上色
            let a = NSTextAttachment(); a.image = img
            a.bounds = NSRect(x: 0, y: -2, width: img.size.width, height: img.size.height)
            out.append(NSAttributedString(attachment: a)); out.append(NSAttributedString(string: " "))
        }
        out.append(NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor.secondaryLabelColor]))
        return out
    }

    public override func layout() {
        super.layout()
        let w: CGFloat = 500, inner = w - 48
        icon.frame = NSRect(x: 24, y: 22, width: 52, height: 52)
        title.frame = NSRect(x: 88, y: 26, width: 300, height: 26)
        // 版本号（检查后换成结果）后面跟「检查更新」链接
        updateButton.sizeToFit()
        updateNote.sizeToFit()
        updateNote.frame = NSRect(x: 88, y: 54, width: min(updateNote.frame.width, w - 88 - 24 - updateButton.frame.width - 8), height: 16)
        updateButton.setFrameOrigin(NSPoint(x: updateNote.frame.maxX + 8, y: updateNote.frame.midY - updateButton.frame.height / 2))
        list.arrange(at: NSPoint(x: 24, y: 92), width: inner)
        func pin(_ v: NSView) { (v.superview as? CardRow)?.pin(v, right: inner - 14) }
        change.sizeToFit(); pin(change)
        keyLabel.sizeToFit(); (keyLabel.superview as? CardRow)?.pin(keyLabel, right: change.frame.minX - 10)
        languagePopup.sizeToFit(); languagePopup.frame.size.width = max(languagePopup.frame.width, 130); pin(languagePopup)
        cornerPopup.sizeToFit(); cornerPopup.frame.size.width = languagePopup.frame.width; pin(cornerPopup)
        (cornerPopup.superview as? CardRow)?.noteWidth(before: cornerPopup)
        for s in [iconSwitch, loginSwitch, pinchSwitch] { s.sizeToFit(); pin(s) }
        (pinchSwitch.superview as? CardRow)?.note(pinchNote, followedBy: trackpad, before: pinchSwitch) // 和欢迎页一样

        doneButton.sizeToFit(); doneButton.frame.size.width = max(doneButton.frame.width, 90)
        doneButton.setFrameOrigin(NSPoint(x: w - 24 - doneButton.frame.width, y: list.frame.maxY + 18))
        github.sizeToFit()
        github.setFrameOrigin(NSPoint(x: 20, y: doneButton.frame.midY - github.frame.height / 2))
        let h = doneButton.frame.maxY + 20
        placeCard(width: w, height: h)
    }

    /// 快捷键、开关改过之后调用，刷新显示。
    public func refresh() {
        keyLabel.stringValue = actions.hotKey()
        languagePopup.selectItem(at: Language.allCases.firstIndex(of: actions.language()) ?? 0)
        iconSwitch.state = actions.iconShown() ? .on : .off
        loginSwitch.state = actions.startup.loginItem() ? .on : .off
        pinchSwitch.state = actions.startup.pinch() == true ? .on : .off
        let c = actions.hotCorner()
        cornerPopup.selectItem(at: HotCorner.allCases.firstIndex(of: c) ?? 0)
        if c.takenBySystem() {
            cornerNote.attributedStringValue = SettingsView.withSymbol("exclamationmark.triangle.fill", .systemOrange, L("系统触发角也用了这个角"))
        } else {
            cornerNote.stringValue = "" // 名字已经说清楚了；只在和系统冲突时提示
        }
        needsLayout = true
    }

    private func show(_ r: UpdateCheck.Result) {
        updateButton.isEnabled = true
        switch r {
        case .upToDate:
            updateState = "upToDate"
            updateNote.attributedStringValue = SettingsView.withSymbol("checkmark.circle.fill", .systemGreen, L("已是最新版本 %@", actions.version))
            updateButton.title = L("检查更新"); newerPage = nil
        case .newer(let v, let page):
            updateState = "newer"
            updateNote.attributedStringValue = SettingsView.withSymbol("arrow.down.circle.fill", .controlAccentColor, L("有新版本 %@", v))
            updateButton.title = L("前往下载"); newerPage = page
        case .failed(let msg):
            updateState = "failed"
            updateNote.stringValue = L("检查失败：%@", msg); updateNote.textColor = .systemRed
            updateButton.title = L("检查更新"); newerPage = nil
        }
        needsLayout = true
    }

    public func finish() { actions.done() }
    @objc private func doneTapped() { finish() }
    @objc private func changeTapped() { actions.changeHotKey() }
    @objc private func githubTapped() { actions.openGitHub() }
    @objc private func iconToggled() { actions.setIconShown(iconSwitch.state == .on); refresh() }
    @objc private func loginToggled() { actions.startup.setLoginItem(loginSwitch.state == .on) }
    @objc private func pinchToggled() { actions.startup.setPinch(pinchSwitch.state == .on); refresh() }
    @objc private func trackpadTapped() { actions.startup.openTrackpadSettings() }
    @objc private func cornerPicked() {
        actions.setHotCorner(HotCorner.allCases[max(0, cornerPopup.indexOfSelectedItem)]); refresh()
    }
    @objc private func languagePicked() {
        let l = Language.allCases[max(0, languagePopup.indexOfSelectedItem)]
        if l != actions.language() { actions.setLanguage(l) }
    }
    @objc private func updateTapped() {
        if let page = newerPage { actions.openPage(page); return }
        updateState = "checking"
        updateNote.stringValue = L("正在检查…"); updateNote.textColor = .secondaryLabelColor
        updateButton.isEnabled = false
        needsLayout = true
        actions.checkUpdate { [weak self] in self?.show($0) }
    }
}
