import AppKit
import DeckfoldCore

/// 启动器右上角「⋯」、菜单栏图标，共用这一个菜单。不常用的设置都在「设置…」里。
public enum MainMenu {
    public struct Actions {
        public var showAll = {}, togglePinch = {}, toggleLogin = {}, openSettings = {}, quit = {}
        public init() {}
    }
    /// pinch 为 nil 表示触控板接口不可用，不显示这一项。
    public static func build(hasRemoved: Bool, pinch: Bool?, login: Bool, _ a: Actions) -> NSMenu {
        let m = NSMenu()
        m.autoenablesItems = false
        func add(_ title: String, on: Bool = false, _ run: @escaping () -> Void) {
            let i = ActionItem(title, run)
            i.state = on ? .on : .off
            m.addItem(i)
        }
        if hasRemoved { add(L("显示屏幕移除的APP"), a.showAll) }
        if let pinch { add(L("四指捏合时打开"), on: pinch, a.togglePinch) }
        add(L("登录时打开"), on: login, a.toggleLogin)
        m.addItem(.separator())
        add(L("设置…"), a.openSettings)
        add(L("退出"), a.quit)
        return m
    }
}
