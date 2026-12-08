import Foundation
import ServiceManagement

/// 登录时打开（系统设置 → 通用 → 登录项）。
public enum LoginItem {
    public static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    /// 用户在系统设置里关掉过：注册了也不生效，要去系统设置里打开。
    public static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    /// 失败时返回错误说明。
    public static func set(_ on: Bool) -> String? {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    public static func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}
