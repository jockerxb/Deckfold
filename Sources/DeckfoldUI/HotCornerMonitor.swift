import AppKit
import DeckfoldCore

/// 监听鼠标进入触发角。鼠标事件的全局监听不需要辅助功能授权。
/// 进角落触发一次，离开角落一段距离后才会再触发；按着鼠标（拖东西）时不触发。
public final class HotCornerMonitor {
    public var onTrigger: () -> Void = {}
    public private(set) var corner: HotCorner = .off
    private var global: Any?, local: Any?
    private var armed = true

    public init() {}

    public func set(_ c: HotCorner) {
        corner = c
        if c == .off { stop() } else { start() }
    }

    private func start() {
        guard global == nil else { return }
        let mask: NSEvent.EventTypeMask = [.mouseMoved]
        global = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] _ in self?.moved() }
        local = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] e in self?.moved(); return e }
    }
    private func stop() {
        for m in [global, local].compactMap({ $0 }) { NSEvent.removeMonitor(m) }
        global = nil; local = nil
    }

    private func moved() {
        let p = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(p, $0.frame, false) }) else { return }
        feed(p, in: screen.frame, buttons: NSEvent.pressedMouseButtons)
    }

    /// 自检直接喂坐标。
    public func feed(_ p: NSPoint, in frame: NSRect, buttons: Int = 0) {
        guard corner != .off else { return }
        if HotCorner.corner(at: p, in: frame) == corner {
            guard armed, buttons == 0 else { return }
            armed = false
            onTrigger()
        } else if HotCorner.corner(at: p, in: frame, size: 40) != corner {
            armed = true // 离开角落 40pt 以外才重新生效，避免在角上抖动反复开关
        }
    }
}
