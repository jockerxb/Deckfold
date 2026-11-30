import AppKit
import Carbon.HIToolbox
import DeckfoldCore

public struct HotKeyConfig: Codable, Equatable {
    public var keyCode: UInt32 = UInt32(kVK_Space)
    public var modifiers: [String] = ["option"]

    public init() {}
    public init(keyCode: UInt32, flags: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        modifiers = Self.table.filter { flags.contains($0.flag) }.map(\.name)
    }

    private static let table: [(name: String, symbol: String, flag: NSEvent.ModifierFlags, carbon: Int)] = [
        ("control", "⌃", .control, controlKey), ("option", "⌥", .option, optionKey),
        ("shift", "⇧", .shift, shiftKey), ("command", "⌘", .command, cmdKey),
    ]
    private var active: Set<String> { Set(modifiers.map { $0.lowercased() }) }

    var carbonModifiers: UInt32 { Self.table.reduce(0) { active.contains($1.name) ? $0 | UInt32($1.carbon) : $0 } }

    private static let functionKeys = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12,
                                       kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
    /// 要有 ⌃⌥⌘ 之一，否则会抢走正常打字；功能键可以单独用。
    public var isValid: Bool {
        !active.isDisjoint(with: ["control", "option", "command"]) || Self.functionKeys.contains(Int(keyCode))
    }

    public var label: String { Self.table.filter { active.contains($0.name) }.map(\.symbol).joined() + keyName }

    private var keyName: String {
        if let i = Self.functionKeys.firstIndex(of: Int(keyCode)) { return "F\(i + 1)" }
        let named = [kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Escape: "⎋", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦",
                     kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
                     kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟", kVK_ANSI_KeypadEnter: "⌤"]
        if let n = named[Int(keyCode)] { return n }
        // 按当前键盘布局取键帽上的字符
        guard let src = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let p = TISGetInputSourceProperty(src, kTISPropertyUnicodeKeyLayoutData) else { return "#\(keyCode)" }
        let data = Unmanaged<CFData>.fromOpaque(p).takeUnretainedValue() as Data
        var dead: UInt32 = 0, n = 0, chars = [UniChar](repeating: 0, count: 4)
        let ok = data.withUnsafeBytes { UCKeyTranslate($0.bindMemory(to: UCKeyboardLayout.self).baseAddress, UInt16(keyCode), UInt16(kUCKeyActionDisplay), 0,
                                                       UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, 4, &n, &chars) }
        let s = String(utf16CodeUnits: chars, count: n).uppercased().trimmingCharacters(in: .whitespacesAndNewlines)
        return ok == noErr && !s.isEmpty ? s : "#\(keyCode)"
    }

    private struct File: Codable { var hotKey: HotKeyConfig }
    private static func url(_ dir: URL) -> URL { dir.appendingPathComponent("config.json") }

    /// 文件不存在或写错了就用默认值，不覆盖用户的文件。
    public static func load(from dir: URL) -> HotKeyConfig {
        (try? Data(contentsOf: url(dir))).flatMap { try? JSONDecoder().decode(File.self, from: $0) }?.hotKey ?? HotKeyConfig()
    }
    public func save(to dir: URL) throws {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try enc.encode(File(hotKey: self)).write(to: Self.url(dir), options: .atomic)
    }

    /// 系统自己的快捷键（聚焦、截屏等）。用 Carbon 注册会显示成功，但实际收不到。
    public var usedBySystem: Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr, let a = list?.takeRetainedValue() as? [[String: Any]] else { return false }
        return a.contains {
            ($0[kHISymbolicHotKeyEnabled] as? Bool) == true && ($0[kHISymbolicHotKeyCode] as? Int) == Int(keyCode)
                && (($0[kHISymbolicHotKeyModifiers] as? Int) ?? -1) & (cmdKey | optionKey | controlKey | shiftKey) == Int(carbonModifiers)
        }
    }
}

public final class HotKey {
    public enum State { case ok, shared, failed }
    public private(set) var state = State.failed
    public private(set) var config: HotKeyConfig
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let action: () -> Void

    init(_ config: HotKeyConfig, action: @escaping () -> Void) {
        self.config = config; self.action = action
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, ctx in
            Unmanaged<HotKey>.fromOpaque(ctx!).takeUnretainedValue().action()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        register()
    }

    func apply(_ c: HotKeyConfig) { config = c; register() }

    func register() {
        suspend()
        (ref, state) = Self.attempt(config, id: 1)
    }
    /// 录制新快捷键期间停用，否则当前组合按不进录制框。
    func suspend() {
        if let r = ref { UnregisterEventHotKey(r); ref = nil }
    }
    /// 试注册一下看能不能用，随即注销。
    public static func probe(_ c: HotKeyConfig) -> State {
        let (r, s) = attempt(c, id: 2)
        if let r { UnregisterEventHotKey(r) }
        return s
    }
    /// 先试独占，这样才知道别的 App 有没有用同一组合；不行再退回共享注册。
    private static func attempt(_ c: HotKeyConfig, id: UInt32) -> (EventHotKeyRef?, State) {
        let hid = EventHotKeyID(signature: 0x444B_4644, id: id)
        for (opt, s) in [(kEventHotKeyExclusive, State.ok), (0, .shared)] {
            var r: EventHotKeyRef?
            if RegisterEventHotKey(c.keyCode, c.carbonModifiers, hid, GetApplicationEventTarget(), OptionBits(opt), &r) == noErr { return (r, s) }
        }
        return (nil, .failed)
    }
}
