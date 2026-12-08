import Foundation

/// 把布局里的引用和实际安装的 App 对上。返回 id → App；对不上的引用保留但不显示。
/// markNew：新加进来的 App 记为「还没打开过」。第一次建布局、导入旧布局时不记。
public func reconcile(_ layout: inout Layout, installed: [InstalledApp], markNew: Bool = false) -> [UUID: InstalledApp] {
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
        if let a = resolved[r.id] {
            // 重新放进来（覆盖安装）且版本没变：是重装，用户要用它。版本变了是更新，不动
            // 读不到版本号多半是还在复制（装到一半），等装完再判断，这次不记
            let complete = a.added > 0 && a.version != nil
            if markNew, complete, let old = r.added, old > 0, a.added > old + 1, a.version == r.version { r.hidden = nil; r.unopened = true }
            r.path = a.path; r.bundleID = a.bundleID; r.name = a.name
            if complete { r.added = a.added; r.version = a.version }
        }
        else if markNew { r.hidden = nil; r.unopened = true } // 卸载了：重装时回到原位，带小蓝点
    }
    let fresh = free.values.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    for a in fresh {
        var ref = AppRef(bundleID: a.bundleID, path: a.path, name: a.name)
        if a.added > 0, a.version != nil { ref.added = a.added; ref.version = a.version }
        if markNew, !refs.isEmpty { ref.unopened = true } // 空布局是第一次建立，不算新装
        resolved[ref.id] = a
        if layout.pages.isEmpty { layout.pages.append([]) }
        layout.pages[layout.pages.count - 1].append(.app(ref))
    }
    layout.normalize(Set(layout.allRefs.filter { resolved[$0.id] != nil && !$0.isHidden }.map(\.id)))
    return resolved
}
