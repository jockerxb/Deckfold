import AppKit
import Carbon.HIToolbox

struct HotKeyConfig: Codable {
    var keyCode: UInt32 = UInt32(kVK_Space)
    var modifiers: [String] = ["option"]

    var carbonModifiers: UInt32 {
        let map = ["option": optionKey, "command": cmdKey, "control": controlKey, "shift": shiftKey]
        return modifiers.reduce(0) { $0 | UInt32(map[$1.lowercased()] ?? 0) }
    }
    var label: String {
        let order = [("control", "⌃"), ("option", "⌥"), ("shift", "⇧"), ("command", "⌘")]
        let m = Set(modifiers.map { $0.lowercased() })
        return order.filter { m.contains($0.0) }.map(\.1).joined()
            + (keyCode == UInt32(kVK_Space) ? "Space" : "键码\(keyCode)")
    }

    /// config.json 不存在时写一份默认的；写错了就用默认值，不覆盖用户的文件。
    static func load(from dir: URL) -> HotKeyConfig {
        struct File: Codable { var hotKey: HotKeyConfig }
        let url = dir.appendingPathComponent("config.json")
        if let d = try? Data(contentsOf: url) {
            return (try? JSONDecoder().decode(File.self, from: d))?.hotKey ?? HotKeyConfig()
        }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? enc.encode(File(hotKey: HotKeyConfig())).write(to: url, options: .withoutOverwriting)
        return HotKeyConfig()
    }
}

final class HotKey {
    enum State { case ok, shared, failed }
    private(set) var state = State.failed
    private var ref: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let config: HotKeyConfig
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

    /// 先试独占，这样才知道别的 App 有没有用同一组合；不行再退回共享注册。
    func register() {
        if let r = ref { UnregisterEventHotKey(r); ref = nil }
        let id = EventHotKeyID(signature: 0x444B_4644, id: 1)
        func attempt(_ options: Int) -> Bool {
            RegisterEventHotKey(config.keyCode, config.carbonModifiers, id, GetApplicationEventTarget(),
                                OptionBits(options), &ref) == noErr
        }
        state = attempt(kEventHotKeyExclusive) ? .ok : attempt(0) ? .shared : .failed
    }
}
