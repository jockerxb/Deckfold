import AppKit
import DeckfoldCore

/// 右上角的「⋯」。平时半透明，鼠标移上去变亮。点击由 LauncherView 统一处理。
final class MoreButton: NSView {
    private let icon = NSImageView(image: NSImage(systemSymbolName: "ellipsis", accessibilityDescription: nil)!)
    private let idle: CGFloat = 0.4
    var onPress: (() -> Void)?

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer!.cornerRadius = 14
        icon.contentTintColor = .white
        icon.symbolConfiguration = .init(pointSize: 16, weight: .semibold)
        icon.autoresizingMask = [.width, .height]
        icon.frame = bounds
        addSubview(icon)
        alphaValue = idle
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
        setAccessibilityElement(true)
        setAccessibilityRole(.menuButton)
        setAccessibilityLabel(L("更多"))
    }
    required init?(coder: NSCoder) { fatalError() }
    override func accessibilityPerformPress() -> Bool { onPress?(); return true }
    override func mouseEntered(with e: NSEvent) { hover(true) }
    override func mouseExited(with e: NSEvent) { hover(false) }
    func hover(_ on: Bool) {
        alphaValue = on ? 1 : idle
        layer!.backgroundColor = on ? NSColor.white.withAlphaComponent(0.16).cgColor : nil
    }
}
