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
        // 和旧启动台一样露出程序坞：放在 Dock(20) 下面，菜单栏另用 MenuBarCover 盖住
        level = Self.launcherLevel
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
    }
    public static let launcherLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)
    public override var canBecomeKey: Bool { true }
    // 系统默认会把窗口往下推，避开菜单栏
    public override func constrainFrameRect(_ r: NSRect, to screen: NSScreen?) -> NSRect { r }
}
