import AppKit
import DeckfoldCore
import DeckfoldUI

/// 设置卡片 + 检查更新（不联网：检查的结果由测试直接给）。
func settingsChecks() {
    // 版本比较和解析
    check(UpdateCheck.isNewer("v0.3", than: "0.2") && UpdateCheck.isNewer("0.10", than: "0.9") && UpdateCheck.isNewer("1.0.1", than: "1.0"), "新版本")
    check(!UpdateCheck.isNewer("v0.2", than: "0.2") && !UpdateCheck.isNewer("0.2", than: "0.2.0") && !UpdateCheck.isNewer("0.1", than: "0.2"), "不是新版本")
    let json = #"{"tag_name":"v0.3","html_url":"https://github.com/jockerxb/Deckfold-Launchpad/releases/tag/v0.3"}"#.data(using: .utf8)!
    check(UpdateCheck.parse(json, current: "0.2") == .newer(version: "0.3", page: URL(string: "https://github.com/jockerxb/Deckfold-Launchpad/releases/tag/v0.3")!), "解析出新版本")
    check(UpdateCheck.parse(json, current: "0.3") == .upToDate, "已是最新")
    if case .failed = UpdateCheck.parse(Data("oops".utf8), current: "0.2") { check(true, "坏数据") } else { check(false, "坏数据") }

    _ = NSApplication.shared
    let model = AppModel(installed: (0..<10).map { app("S\($0)") })
    let v = LauncherView(model: model), w = OverlayPanel()
    w.setFrame(NSRect(x: 0, y: 0, width: 1512, height: 982), display: false)
    w.contentView = v
    var done = 0, changed = 0, icon = false, lang = Language.system, opened: [URL] = [], github = 0, launched = 0
    var pending: ((UpdateCheck.Result) -> Void)?
    var corner = HotCorner.off
    var login = false, pinch: Bool? = false, trackpad = 0
    v.onLaunch = { _ in launched += 1 }
    var a = SettingsView.Actions()
    a.hotKey = { "⌥Space" }; a.changeHotKey = { changed += 1 }
    a.language = { lang }; a.setLanguage = { lang = $0 }
    a.iconShown = { icon }; a.setIconShown = { icon = $0 }
    a.hotCorner = { corner }; a.setHotCorner = { corner = $0 }
    a.startup.loginItem = { login }; a.startup.setLoginItem = { login = $0 }
    a.startup.pinch = { pinch }; a.startup.setPinch = { pinch = $0 }; a.startup.openTrackpadSettings = { trackpad += 1 }
    a.version = "0.2"; a.checkUpdate = { pending = $0 }; a.openPage = { opened.append($0) }; a.openGitHub = { github += 1 }
    a.done = { done += 1; v.endOverlay() }
    func start() { v.startOverlay(SettingsView(a)); v.layoutSubtreeIfNeeded() }
    func s() -> SettingsView { v.settings! }
    func controls(_ n: NSView) -> [NSControl] { n.subviews.flatMap { (($0 as? NSButton ?? $0 as? NSSwitch).map { [$0] } ?? []) + controls($0) } }
    func button(_ t: String) -> NSButton { controls(s()).compactMap { $0 as? NSButton }.first { $0.title == t && !($0 is NSPopUpButton) }! }
    func key(_ c: UInt16) {
        v.keyDown(with: NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: w.windowNumber, context: nil,
                                         characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: c)!)
    }
    start(); v.prepareToShow()
    check(s().titleText == "设置" && v.onboarding == nil, "打开设置")
    check(s().updateText == "Deckfold 0.2", "标题下显示当前版本，后面是检查更新链接")
    check(w.firstResponder === v, "设置期间焦点不在搜索框")
    func images(_ n: NSView) -> [NSImageView] { n.subviews.flatMap { (($0 as? NSImageView).map { [$0] } ?? []) + images($0) } }
    check(images(s()).count == 7 && images(s()).allSatisfy { ($0.image?.size.width ?? 0) > 0 }, "App 图标和每行的图标都存在（系统没有的符号会显示成空白）")
    for c in controls(s()) {
        let p = c.convert(NSPoint(x: c.bounds.midX, y: c.bounds.midY), to: v.superview)
        check(v.hitTest(p) === c, "控件能点到：\((c as? NSButton)?.title ?? "开关")")
        check(v.bounds.contains(c.convert(c.bounds, to: v)), "控件在屏幕内")
    }
    button("更改…").performClick(nil); check(changed == 1, "更改快捷键")
    let sw = controls(s()).compactMap { $0 as? NSSwitch }
    check(sw.count == 3 && sw.allSatisfy { $0.state == .off }, "捏合、登录时打开、菜单栏图标三个开关，默认关")
    func flip(_ x: NSSwitch) { x.state = .on; x.sendAction(x.action, to: x.target) }
    flip(sw[0]); check(pinch == true && sw[0].state == .on, "打开四指捏合")
    flip(sw[1]); check(login && sw[1].state == .on, "打开登录时打开")
    flip(sw[2]); check(icon && sw[2].state == .on, "打开菜单栏图标")
    button("触控板设置").performClick(nil); check(trackpad == 1, "捏合那一行的触控板设置链接")
    let pop = controls(s()).compactMap { $0 as? NSPopUpButton }[0] // 顺序：快捷键、语言、触发角…
    check(pop.itemTitles == ["跟随系统", "简体中文", "English"] && pop.indexOfSelectedItem == 0, "语言下拉，默认跟随系统")
    pop.selectItem(at: 2); pop.sendAction(pop.action, to: pop.target); check(lang == .english, "选语言")
    let cp = controls(s()).compactMap { $0 as? NSPopUpButton }[1]
    check(cp.itemTitles == ["关闭", "左上角", "右上角", "左下角", "右下角"] && cp.indexOfSelectedItem == 0, "触发角下拉，默认关闭")
    cp.selectItem(at: 4); cp.sendAction(cp.action, to: cp.target)
    check(corner == .bottomRight && cp.indexOfSelectedItem == 4, "选触发角")
    check(s().cornerText.isEmpty || s().cornerText == "系统触发角也用了这个角", "触发角只在和系统冲突时有说明")
    button("检查更新").performClick(nil)
    check(s().updateState == "checking" && !button("检查更新").isEnabled, "检查中按钮不可点")
    pending?(.upToDate); check(s().updateText == "已是最新版本 0.2" && button("检查更新").isEnabled, "已是最新")
    button("检查更新").performClick(nil)
    let page = URL(string: "https://github.com/jockerxb/Deckfold-Launchpad/releases/tag/v0.3")!
    pending?(.newer(version: "0.3", page: page)); check(s().updateText == "有新版本 0.3" && s().updateButtonTitle == "前往下载", "有新版本")
    button("前往下载").performClick(nil); check(opened == [page], "前往下载打开发布页")
    button("GitHub 主页").performClick(nil); check(github == 1, "GitHub 主页")
    let mid = v.center(of: model.layout.allRefs[0].id)!
    for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let e = NSEvent.mouseEvent(with: t, location: v.convert(mid, to: nil), modifierFlags: [], timestamp: 0, windowNumber: w.windowNumber,
                                   context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
        t == .leftMouseDown ? v.mouseDown(with: e) : v.mouseUp(with: e)
    }
    check(launched == 0, "设置期间点不到后面的图标")
    button("完成").performClick(nil); check(done == 1 && v.overlay == nil && w.firstResponder !== v, "完成后回到启动器")
    start(); key(53); check(done == 2 && v.overlay == nil, "Esc 关闭")
    start(); button("检查更新").performClick(nil); pending?(.failed("离线")); check(s().updateText == "检查失败：离线", "检查失败")
    pinch = nil; start()
    check(controls(s()).compactMap { $0 as? NSSwitch }.count == 2 && !controls(s()).contains { ($0 as? NSButton)?.title == "触控板设置" }, "触控板接口不可用时没有捏合这一行")
    button("完成").performClick(nil)
    key(36); check(done == 3, "回车关闭")

    hotCornerChecks()
}

func hotCornerChecks() {
    let f = NSRect(x: 0, y: 0, width: 1512, height: 982)
    check(HotCorner.corner(at: NSPoint(x: 0, y: 981), in: f) == .topLeft && HotCorner.corner(at: NSPoint(x: 1511, y: 981.5), in: f) == .topRight
          && HotCorner.corner(at: NSPoint(x: 0, y: 0), in: f) == .bottomLeft && HotCorner.corner(at: NSPoint(x: 1511, y: 0), in: f) == .bottomRight, "四个角")
    check(HotCorner.corner(at: NSPoint(x: 0, y: 500), in: f) == .off && HotCorner.corner(at: NSPoint(x: 700, y: 981), in: f) == .off, "边上不算角")
    let side = NSRect(x: 1512, y: 0, width: 1920, height: 1080) // 第二块屏幕
    check(HotCorner.corner(at: NSPoint(x: 3431, y: 1079), in: side) == .topRight, "副屏的角")
    let m = HotCornerMonitor(); var n = 0
    m.onTrigger = { n += 1 }
    m.feed(NSPoint(x: 1511, y: 981), in: f); check(n == 0, "关闭时不触发")
    m.set(.topRight)
    m.feed(NSPoint(x: 700, y: 500), in: f); m.feed(NSPoint(x: 1511, y: 981), in: f); check(n == 1, "进角触发")
    m.feed(NSPoint(x: 1510, y: 980), in: f); m.feed(NSPoint(x: 1500, y: 970), in: f); m.feed(NSPoint(x: 1511, y: 981), in: f)
    check(n == 1, "角上抖动不重复触发")
    m.feed(NSPoint(x: 1300, y: 800), in: f); m.feed(NSPoint(x: 1511, y: 981), in: f); check(n == 2, "离开后再进来触发")
    m.feed(NSPoint(x: 1300, y: 800), in: f); m.feed(NSPoint(x: 1511, y: 981), in: f, buttons: 1); check(n == 2, "拖东西时不触发")
    m.feed(NSPoint(x: 0, y: 981), in: f); check(n == 2, "别的角不触发")
    m.set(.off)
}
