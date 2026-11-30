import Foundation

/// 把布局里的引用和实际安装的 App 对上。返回 id → App；对不上的引用保留但不显示。
public func reconcile(_ layout: inout Layout, installed: [InstalledApp]) -> [UUID: InstalledApp] {
    var resolved: [UUID: InstalledApp] = [:]
    var free = Dictionary(installed.map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
    let refs = layout.allRefs

    func take(_ ref: AppRef, _ app: InstalledApp) { resolved[ref.id] = app; free[app.path] = nil }

    for r in refs { // 1. 路径和 ID 都相同
        if let a = free[r.path], a.bundleID == r.bundleID { take(r, a) }
    }
    for r in refs where resolved[r.id] == nil { // 2. App 被移动过：该 ID 只对应一个 App
        guard let id = r.bundleID else { continue }
        let c = free.values.filter { $0.bundleID == id }
        if c.count == 1 { take(r, c[0]) }
    }
    for r in refs where resolved[r.id] == nil { // 3. 同一路径，ID 变了
        if let a = free[r.path] { take(r, a) }
    }
    layout.updateRefs { r in
        if let a = resolved[r.id] { r.path = a.path; r.bundleID = a.bundleID; r.name = a.name }
    }
    let fresh = free.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    for a in fresh {
        let ref = AppRef(bundleID: a.bundleID, path: a.path, name: a.name)
        resolved[ref.id] = a
        if layout.pages.isEmpty { layout.pages.append([]) }
        layout.pages[layout.pages.count - 1].append(.app(ref))
    }
    layout.normalize(Set(layout.allRefs.filter { resolved[$0.id] != nil && !$0.isHidden }.map(\.id)))
    return resolved
}
