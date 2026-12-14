import AppKit
import DeckfoldCore

/// 「⋯ → 设置…」：盖在启动器上的卡片，样式和欢迎页一致。
public final class SettingsView: NSView, LauncherOverlay {
    public struct Actions {
        public var hotKey: () -> String = { "" }
        public var changeHotKey = {}, openGitHub = {}, done = {}
        public var language: () -> Language = { .system }
        public var setLanguage: (Language) -> Void = { _ in }
        public var iconShown: () -> Bool = { false }
        public var setIconShown: (Bool) -> Void = { _ in }
        public var loginItem: () -> Bool = { false }
        public var setLoginItem: (Bool) -> Void = { _ in }
        public var pinch: () -> Bool? = { nil }   // nil：触控板接口不可用，不显示这一行
        public var setPinch: (Bool) -> Void = { _ in }
        public var openTrackpadSettings = {}
        public var hotCorner: () -> HotCorner = { .off }
        public var setHotCorner: (HotCorner) -> Void = { _ in }
        public var version = ""
        public var checkUpdate: (@escaping (UpdateCheck.Result) -> Void) -> Void = { _ in }
        public var openPage: (URL) -> Void = { _ in }
        public init() {}
    }
    private final class Flipped: NSView { override var isFlipped: Bool { true } }
    private final class Glass: NSVisualEffectView { override var isFlipped: Bool { true } }

    private let actions: Actions
    private let card = Glass(), list = Flipped(), tint = CardTint()
    private let icon = NSImageView()
    private let title = NSTextField(labelWithString: L("设置"))
    private let keyLabel = NSTextField(labelWithString: "")
    private let change = SettingsView.link(L("更改…"))
    private let languagePopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let iconSwitch = NSSwitch()
    private let loginSwitch = NSSwitch()
    private let pinchSwitch = NSSwitch()
    private let pinchNote = NSTextField(labelWithString: L("需关掉系统手势“App”"))
    private let trackpad = SettingsView.link(L("触控板设置"))
    private let cornerPopup = NSPopUpButton(frame: .zero, pullsDown: false)
    private let cornerNote = NSTextField(labelWithString: "")
    private let updateNote = NSTextField(labelWithString: "")
    private let updateButton = SettingsView.link(L("检查更新")) // 标题下面，跟在版本号后面
    private let github = SettingsView.link(L("GitHub 主页"))
    private let doneButton = NSButton(title: L("完成"), target: nil, action: nil)
    private var rows: [NSView] = []
    private var separators: [CALayer] = []
    private var newerPage: URL?
    public private(set) var updateState = ""

    public override var isFlipped: Bool { true }
    public var titleText: String { title.stringValue }
    public var updateText: String { updateNote.stringValue.replacingOccurrences(of: "\u{FFFC} ", with: "") }
    public var cornerText: String { cornerNote.stringValue.replacingOccurrences(of: "\u{FFFC} ", with: "") }
    public var updateButtonTitle: String { updateButton.title }

    public init(_ a: Actions) {
        actions = a
        super.init(frame: .zero)
        wantsLayer = true
        layer!.backgroundColor = NSColor.black.withAlphaComponent(0.45).cgColor
        card.appearance = NSApp.effectiveAppearance // 跟随系统浅色/深色（启动器本身固定深色）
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
        title.font = .systemFont(ofSize: 20, weight: .bold)
        updateNote.stringValue = a.version.isEmpty ? L("开发版") : "Deckfold \(a.version)"
        keyLabel.font = .systemFont(ofSize: 17, weight: .semibold)
        updateNote.font = .systemFont(ofSize: 12); updateNote.textColor = .secondaryLabelColor
        updateNote.lineBreakMode = .byTruncatingTail

        for l in Language.allCases { languagePopup.addItem(withTitle: l.nativeName ?? L("跟随系统")) }
        languagePopup.controlSize = .regular
        for c in HotCorner.allCases { cornerPopup.addItem(withTitle: c.title) }
        cornerPopup.target = self; cornerPopup.action = #selector(cornerPicked)
        cornerNote.font = .systemFont(ofSize: 12); cornerNote.lineBreakMode = .byTruncatingTail
        change.target = self; change.action = #selector(changeTapped)
        languagePopup.target = self; languagePopup.action = #selector(languagePicked)
        iconSwitch.target = self; iconSwitch.action = #selector(iconToggled)
        loginSwitch.target = self; loginSwitch.action = #selector(loginToggled)
        pinchSwitch.target = self; pinchSwitch.action = #selector(pinchToggled)
        trackpad.target = self; trackpad.action = #selector(trackpadTapped)
        trackpad.font = .systemFont(ofSize: 12)
        pinchNote.font = .systemFont(ofSize: 12); pinchNote.textColor = .secondaryLabelColor
        updateButton.target = self; updateButton.action = #selector(updateTapped)
        updateButton.font = .systemFont(ofSize: 12)
        github.target = self; github.action = #selector(githubTapped)
        doneButton.target = self; doneButton.action = #selector(doneTapped)
        doneButton.bezelStyle = .rounded; doneButton.controlSize = .large; doneButton.bezelColor = .controlAccentColor
        doneButton.keyEquivalent = "\r"

        let key = row("keyboard", L("打开快捷键"), note: nil)
        for v in [keyLabel, change] as [NSView] { key.addSubview(v) }
        let login = row("power", L("登录时打开"), note: nil)
        login.addSubview(loginSwitch)
        let lang = row("globe", L("语言"), note: label(L("切换后会重新打开 Deckfold")))
        lang.addSubview(languagePopup)
        let corner = row("rectangle.inset.topright.filled", L("触发角"), note: cornerNote)
        corner.addSubview(cornerPopup)
        let bar = row("menubar.rectangle", L("菜单栏显示图标"), note: nil)
        bar.addSubview(iconSwitch)
        rows = [key, lang, corner]
        if a.pinch() != nil {
            let p = row("hand.pinch", L("四指捏合时打开"), note: pinchNote)
            for v in [pinchSwitch, trackpad] as [NSView] { p.addSubview(v) }
            rows.append(p)
        }
        rows += [login, bar]
        for r in rows { list.addSubview(r) }
        for v in [icon, title, updateNote, updateButton, list, github, doneButton] as [NSView] { card.addSubview(v) }
        addSubview(card)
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

    private static func link(_ t: String) -> NSButton {
        let b = NSButton(title: t, target: nil, action: nil)
        b.isBordered = false
        b.font = .systemFont(ofSize: 13)
        b.contentTintColor = .linkColor
        return b
    }
    private func label(_ s: String) -> NSTextField {
        let l = NSTextField(labelWithString: s)
        l.font = .systemFont(ofSize: 12); l.textColor = .secondaryLabelColor
        return l
    }
    /// 一行：左边图标，中间名称（和说明），右边的控件由调用方加。
    private var parts: [ObjectIdentifier: (img: NSView, name: NSView, note: NSTextField?)] = [:]
    private func row(_ symbol: String, _ name: String, note: NSTextField?) -> NSView {
        let r = Flipped()
        let img = NSImageView(image: NSImage(systemSymbolName: symbol, accessibilityDescription: nil) ?? NSImage())
        img.symbolConfiguration = .init(pointSize: 17, weight: .regular)
        img.contentTintColor = .secondaryLabelColor
        img.frame = NSRect(x: 14, y: 17, width: 24, height: 24)
        let n = NSTextField(labelWithString: name)
        n.font = .systemFont(ofSize: 14)
        n.frame = NSRect(x: 50, y: note == nil ? 19 : 10, width: 200, height: 18)
        for v in [img, n] as [NSView] { r.addSubview(v) }
        if let note { note.frame = NSRect(x: 50, y: 31, width: 200, height: 16); r.addSubview(note) }
        parts[ObjectIdentifier(r)] = (img, n, note)
        return r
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
        // 有说明的行高一些，没有说明的矮一些
        var y: CGFloat = 0
        for (i, r) in rows.enumerated() {
            let p = parts[ObjectIdentifier(r)]
            let noted = p?.note.map { !$0.attributedStringValue.string.isEmpty } ?? false
            let h: CGFloat = noted ? 58 : 46
            r.frame = NSRect(x: 0, y: y, width: inner, height: h)
            y += h
            p?.note?.isHidden = !noted
            p?.name.frame.origin.y = noted ? 10 : (h - 18) / 2
            p?.img.frame.origin.y = (h - 24) / 2
            if i > 0, r.layer == nil {
                r.wantsLayer = true
                let line = CALayer()
                line.frame = CGRect(x: 14, y: 0, width: inner - 28, height: 1)
                r.layer!.addSublayer(line)
                separators.append(line)
            }
        }
        list.frame = NSRect(x: 24, y: 92, width: inner, height: y)
        // 按控件看得见的部分（alignment rect）上下居中；下拉框的 frame 下方多留了阴影，直接按 frame 居中会偏上
        func right(_ v: NSView, _ x: CGFloat) {
            let h = v.superview?.frame.height ?? 58
            v.setFrameOrigin(NSPoint(x: x - v.frame.width, y: 0))
            let a = v.alignmentRect(forFrame: v.frame)
            v.setFrameOrigin(NSPoint(x: x - v.frame.width, y: (h - a.height) / 2 - (a.minY - v.frame.minY)))
        }
        change.sizeToFit(); right(change, inner - 14)
        keyLabel.sizeToFit(); right(keyLabel, change.frame.minX - 10)
        languagePopup.sizeToFit(); languagePopup.frame.size.width = max(languagePopup.frame.width, 130); right(languagePopup, inner - 14)
        cornerPopup.sizeToFit(); cornerPopup.frame.size.width = languagePopup.frame.width; right(cornerPopup, inner - 14)
        cornerNote.frame.size.width = cornerPopup.frame.minX - 8 - 50
        iconSwitch.sizeToFit(); right(iconSwitch, inner - 14)
        loginSwitch.sizeToFit(); right(loginSwitch, inner - 14)
        pinchSwitch.sizeToFit(); right(pinchSwitch, inner - 14)
        // 说明后面紧跟「触控板设置」链接，和欢迎页一样
        trackpad.sizeToFit()
        pinchNote.sizeToFit()
        pinchNote.frame.size.width = min(pinchNote.frame.width, pinchSwitch.frame.minX - 8 - 50 - trackpad.frame.width - 2)
        pinchNote.setFrameOrigin(NSPoint(x: 50, y: 31))
        trackpad.setFrameOrigin(NSPoint(x: pinchNote.frame.maxX + 2, y: 31 + (16 - trackpad.frame.height) / 2))

        doneButton.sizeToFit(); doneButton.frame.size.width = max(doneButton.frame.width, 90)
        doneButton.setFrameOrigin(NSPoint(x: w - 24 - doneButton.frame.width, y: list.frame.maxY + 18))
        github.sizeToFit()
        github.setFrameOrigin(NSPoint(x: 20, y: doneButton.frame.midY - github.frame.height / 2))
        let h = doneButton.frame.maxY + 20
        card.frame = NSRect(x: (bounds.width - w) / 2, y: (bounds.height - h) / 2, width: w, height: h).integral
        tint.frame = card.bounds
        card.effectiveAppearance.performAsCurrentDrawingAppearance {
            tint.paint()
            list.layer!.backgroundColor = NSColor.labelColor.withAlphaComponent(0.04).cgColor
            list.layer!.borderColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor
            for l in separators { l.backgroundColor = NSColor.labelColor.withAlphaComponent(0.1).cgColor }
        }
    }

    /// 快捷键、开关改过之后调用，刷新显示。
    public func refresh() {
        keyLabel.stringValue = actions.hotKey()
        languagePopup.selectItem(at: Language.allCases.firstIndex(of: actions.language()) ?? 0)
        iconSwitch.state = actions.iconShown() ? .on : .off
        loginSwitch.state = actions.loginItem() ? .on : .off
        pinchSwitch.state = actions.pinch() == true ? .on : .off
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
    @objc private func loginToggled() { actions.setLoginItem(loginSwitch.state == .on) }
    @objc private func pinchToggled() { actions.setPinch(pinchSwitch.state == .on); refresh() }
    @objc private func trackpadTapped() { actions.openTrackpadSettings() }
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
    /// 只有按钮、开关、下拉菜单自己接收点击，其余归启动器（并被忽略）。
    public func control(at p: NSPoint) -> NSView? {
        let hit = card.hitTest(convert(p, from: superview))
        return hit is NSButton || hit is NSSwitch ? hit : nil
    }
}

/// 毛玻璃上的一层窗口底色。卡片下面有压暗遮罩，只靠毛玻璃会发灰，叠一层才接近系统弹窗的亮度。
final class CardTint: NSView {
    override init(frame: NSRect) { super.init(frame: frame); wantsLayer = true; autoresizingMask = [.width, .height] }
    required init?(coder: NSCoder) { fatalError() }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
    /// 在 performAsCurrentDrawingAppearance 里调用
    func paint() { layer!.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(1).cgColor }
}
