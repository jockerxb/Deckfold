import AppKit

/// 启动器右上角「⋯」、菜单栏图标，共用这一个菜单。
public enum MainMenu {
    /// pinch 为 nil 表示触控板接口不可用，不显示这一项。
    public static func build(hasRemoved: Bool, pinch: Bool?, iconShown: Bool, showAll: @escaping () -> Void,
                             togglePinch: @escaping () -> Void, toggleIcon: @escaping () -> Void) -> NSMenu {
        let m = NSMenu()
        m.autoenablesItems = false
        if hasRemoved { m.addItem(ActionItem("显示屏幕移除的APP", showAll)) }
        if let pinch {
            let i = ActionItem("四指捏合打开", togglePinch)
            i.state = pinch ? .on : .off
            m.addItem(i)
        }
        let icon = ActionItem("菜单栏显示图标", toggleIcon)
        icon.state = iconShown ? .on : .off
        m.addItem(icon)
        return m
    }
}
