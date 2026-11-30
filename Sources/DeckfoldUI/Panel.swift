import AppKit

public final class OverlayPanel: NSPanel {
    public init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        // 高于菜单栏(24)和 Dock(20)；不用 screenSaver 级，以免压住输入法候选窗
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    }
    public override var canBecomeKey: Bool { true }
    // 系统默认会把窗口往下推，避开菜单栏
    public override func constrainFrameRect(_ r: NSRect, to screen: NSScreen?) -> NSRect { r }
}
