import Foundation
import DeckfoldCore
var failures = 0, count = 0
func check(_ ok: Bool, _ msg: String, line: Int = #line) {
    count += 1
    if !ok { failures += 1; print("✗ L\(line) \(msg)") }
}
let cmd = CommandLine.arguments.dropFirst().first
// 只跑改动的模块：DeckfoldCheck core / wallpaper / watcher / ui / pinch / guide / settings / hotkey / l10n / services；全部：DeckfoldCheck all（发版时用）
let modules: [String: () -> Void] = ["core": coreChecks, "wallpaper": wallpaperChecks, "watcher": watcherChecks, "pinch": pinchChecks, "guide": guideChecks, "hotkey": hotKeyChecks, "l10n": l10nChecks, "services": servicesChecks, "settings": settingsChecks, "ui": { uiChecks(); dispatchChecks() }]
if cmd == "all" { for k in modules.keys.sorted() { modules[k]!() } }
else if let m = cmd.flatMap({ modules[$0] }) { m() }
else if cmd != "live" { print("用法：DeckfoldCheck core|wallpaper|watcher|ui|pinch|guide|settings|hotkey|l10n|services|live|all"); exit(2) }
if cmd == "live" { live() }
print(failures == 0 ? "✓ \(count) 项通过" : "✗ \(failures)/\(count) 项失败")
exit(failures == 0 ? 0 : 1)
