import AppKit

/// 盖住菜单栏的窄条。启动器窗口要放在程序坞下面（层级 20 以下），菜单栏（24）就会压在它上面；
/// 旧启动台露出程序坞、遮住菜单栏，所以单独用这一条比菜单栏高的窗口，画同样的背景，和下面接成一片。
final class MenuBarCover: NSPanel {
    private let backdrop = NSVisualEffectView()
    private let wallpaper = NSView()
    private let shade = NSView()
    private let dim = NSView()
    var onClick: (() -> Void)?

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let root = NSView()
        root.wantsLayer = true
        root.layer!.masksToBounds = true
        contentView = root
        // 和 LauncherView 的背景同样三层
        backdrop.material = .fullScreenUI; backdrop.blendingMode = .behindWindow; backdrop.state = .active
        wallpaper.wantsLayer = true; wallpaper.layer!.contentsGravity = .resizeAspectFill
        shade.wantsLayer = true; shade.layer!.backgroundColor = NSColor.black.withAlphaComponent(0.22).cgColor
        dim.wantsLayer = true; dim.layer!.backgroundColor = NSColor.black.withAlphaComponent(0.45).cgColor
        dim.isHidden = true
        for v in [backdrop, wallpaper, shade, dim] { root.addSubview(v) }
    }

    override var canBecomeKey: Bool { false }
    override func constrainFrameRect(_ r: NSRect, to screen: NSScreen?) -> NSRect { r }

    /// 菜单栏高度；菜单栏设成自动隐藏时 visibleFrame 不扣它，按系统菜单栏厚度算
    static func height(of s: NSScreen) -> CGFloat {
        max(s.frame.maxY - s.visibleFrame.maxY, s.safeAreaInsets.top, NSStatusBar.system.thickness)
    }

    func place(on s: NSScreen) {
        let h = Self.height(of: s)
        setFrame(NSRect(x: s.frame.minX, y: s.frame.maxY - h, width: s.frame.width, height: h), display: false)
        // 壁纸按整块屏幕的尺寸铺，只露出顶上这一条，裁切位置就和启动器一致
        let full = NSRect(x: 0, y: h - s.frame.height, width: s.frame.width, height: s.frame.height)
        for v in [backdrop, wallpaper, shade, dim] { v.frame = full }
    }

    func setWallpaper(_ img: CGImage?) {
        wallpaper.layer!.contents = img
        wallpaper.isHidden = img == nil
    }

    /// 设置卡片、欢迎页弹出时，启动器整体压暗，这一条也要跟着
    func setDimmed(_ on: Bool) { dim.isHidden = !on }

    override func sendEvent(_ e: NSEvent) {
        if e.type == .leftMouseUp { onClick?() }
        if e.type == .leftMouseDown || e.type == .leftMouseUp || e.type == .rightMouseDown { return }
        super.sendEvent(e)
    }
}
