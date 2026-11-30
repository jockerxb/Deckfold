import AppKit
import DeckfoldCore

/// 更改快捷键的小窗口：按下新组合，当场提示能不能用。
final class ShortcutRecorder {
    private let combo = NSTextField(labelWithString: "")
    private let note = NSTextField(wrappingLabelWithString: "")
    private let alert = NSAlert()
    private(set) var candidate: HotKeyConfig?

    /// 返回要保存的配置；取消为 nil。
    func run(current: HotKeyConfig) -> HotKeyConfig? {
        alert.messageText = L("更改快捷键")
        alert.informativeText = L("按下新的组合键。要包含 ⌃、⌥、⌘ 中的一个，或使用功能键。")
        alert.addButton(withTitle: L("存储")).isEnabled = false
        alert.addButton(withTitle: L("取消")).keyEquivalent = "\u{1b}"
        alert.addButton(withTitle: L("恢复默认（%@）", HotKeyConfig().label))
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 84))
        combo.frame = NSRect(x: 0, y: 44, width: 300, height: 36)
        combo.font = .systemFont(ofSize: 28, weight: .semibold); combo.alignment = .center
        combo.stringValue = current.label
        note.frame = NSRect(x: 0, y: 0, width: 300, height: 38)
        note.alignment = .center; note.textColor = .secondaryLabelColor
        box.addSubview(combo); box.addSubview(note)
        alert.accessoryView = box
        let monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [self] e in // 必须强引用：调用方不会留着本对象
            let flags = e.modifierFlags.intersection([.control, .option, .shift, .command])
            if flags.isEmpty, e.keyCode == 53 || e.keyCode == 36 || e.keyCode == 76 { return e } // Esc、回车归按钮
            record(HotKeyConfig(keyCode: UInt32(e.keyCode), flags: flags))
            return nil
        }
        defer { monitor.map(NSEvent.removeMonitor) }
        switch alert.runModal() {
        case .alertFirstButtonReturn: return candidate
        case .alertThirdButtonReturn: return HotKeyConfig()
        default: return nil
        }
    }

    private func record(_ c: HotKeyConfig) {
        combo.stringValue = c.label
        let (text, ok) = Self.judge(c)
        note.stringValue = text
        candidate = ok ? c : nil
        alert.buttons[0].isEnabled = ok
    }

    static func judge(_ c: HotKeyConfig) -> (String, Bool) {
        guard c.isValid else { return (L("要包含 ⌃、⌥、⌘ 中的一个，或使用功能键。"), false) }
        if c.usedBySystem { return (L("系统正在使用这个组合，请换一个。"), false) }
        switch HotKey.probe(c) {
        case .ok: return (L("可以使用。"), true)
        case .shared: return (L("其他 App 也在用这个组合，两边可能同时响应。"), true)
        case .failed: return (L("这个组合不可用，请换一个。"), false)
        }
    }
}
