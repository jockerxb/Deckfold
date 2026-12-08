import AppKit
import Foundation
import DeckfoldCore
import DeckfoldUI

func app(_ n: String, id: String? = nil) -> InstalledApp {
    InstalledApp(path: "/Applications/\(n).app", bundleID: id ?? "t.\(n)", name: n)
}
func names(_ items: [Item]) -> [String] {
    items.map { switch $0 { case .app(let a): return a.name; case .folder(let f): return "[" + f.name + "]" } }
}

func coreChecks() {
    // 重排、溢出
    let many = (0..<80).map { app(String(format: "A%02d", $0)) }
    var l = Layout()
    let present = Set(reconcile(&l, installed: many).keys)
    check(l.pages.map(\.count) == [35, 35, 10], "分页 \(l.pages.map(\.count))")
    let last = l.pages[2][9].id
    l.move(last, page: 0, slot: 0, present: present)
    check(names(l.pages[0]).first == "A79" && l.pages.map(\.count) == [35, 35, 10], "跨页移动级联")
    check(names(l.pages[1]).first == "A34", "挤到下一页开头")
    // 文件夹
    let a = l.pages[0][0], b = l.pages[0][1]
    let fid = l.merge(a.id, onto: b.id)!
    check(l.folder(fid)?.apps.map(\.name) == ["A00", "A79"], "合并")
    check(l.pages[0].count == 34, "合并后原位置空出")
    l.moveInFolder(fid, app: a.id, slot: 0, present: present)
    check(l.folder(fid)?.apps.first?.name == "A79", "文件夹内重排")
    check(l.merge(fid, onto: l.pages[0][3].id) == nil, "文件夹不能嵌套")
    l.extract(a.id, from: fid, page: 2, slot: 0, present: present)
    check(l.folder(fid)?.apps.count == 1, "只剩一个时保留")
    let pos = l.pages[0].firstIndex { $0.id == fid }!
    var ds = l
    ds.dissolveIfSingle(fid, present: present)
    check(ds.folder(fid) == nil && ds.pages[0][pos].id == b.id && ds.allRefs.count == 80, "只剩一个时解散，放回原位")
    var ghost = l // 剩一个可见 + 一个已卸载：解散且记录保留
    let gone = AppRef(bundleID: "t.gone", path: "/Applications/gone.app", name: "gone")
    ghost.updateFolder(fid) { $0.apps.append(gone) }
    ghost.dissolveIfSingle(fid, present: present)
    check(ghost.folder(fid) == nil && ghost.allRefs.contains { $0.id == gone.id }, "解散时保留已卸载的记录")
    var hid = l // 剩一个可见 + 一个隐藏：不解散
    var h = gone; h.hidden = true
    hid.updateFolder(fid) { $0.apps.append(h) }
    hid.dissolveIfSingle(fid, present: present)
    check(hid.folder(fid) != nil, "隐藏的也算成员")
    l.extract(b.id, from: fid, page: 2, slot: 0, present: present)
    check(l.folder(fid) == nil, "清空后删除")
    l.normalize(present)
    check(Set(l.allRefs.map(\.id)) == present && l.allRefs.count == 80, "不丢不重")
    // 卸载只隐藏、重装回原位、移动后重新匹配、副本
    var m = Layout()
    let x = app("X"), y = app("Y"), z = app("Z")
    _ = reconcile(&m, installed: [x, y, z])
    let before = m
    var r = reconcile(&m, installed: [x, z])
    check(r.count == 2 && names(m.visiblePages(Set(r.keys))[0]) == ["X", "Z"], "卸载只隐藏")
    check(m == before, "数据不变")
    let hiddenPresent = Set(r.keys)
    var mm = m
    mm.move(m.pages[0][2].id, page: 0, slot: 0, present: hiddenPresent)
    check(names(mm.pages[0]) == ["Z", "X", "Y"], "有隐藏项时移动")
    r = reconcile(&m, installed: [x, y, z])
    check(r.count == 3 && m == before, "重装回原位")
    let moved = InstalledApp(path: "/Applications/sub/Y.app", bundleID: "t.Y", name: "Y")
    _ = reconcile(&m, installed: [x, moved, z])
    check(m.allRefs.count == 3 && m.allRefs[1].path == "/Applications/sub/Y.app", "移动后匹配")
    // 新装的 App：小蓝点标记
    var nl = Layout()
    _ = reconcile(&nl, installed: [x, y], markNew: true)
    check(nl.allRefs.allSatisfy { !$0.isUnopened }, "空布局第一次建立不算新装")
    var nl2 = Layout()
    _ = reconcile(&nl2, installed: [x, y])
    _ = reconcile(&nl2, installed: [x, y, z], markNew: true)
    check(nl2.allRefs.map(\.isUnopened) == [false, false, true], "已有布局里多出来的算新装")
    _ = reconcile(&nl2, installed: [x, y, z], markNew: true)
    check(nl2.allRefs.map(\.isUnopened) == [false, false, true], "再扫描保持标记")
    var nl3 = Layout()
    _ = reconcile(&nl3, installed: [x])
    _ = reconcile(&nl3, installed: [x, y])
    check(nl3.allRefs.allSatisfy { !$0.isUnopened }, "不要求标记时不标")
    nl2.updateRefs { if $0.name == "X" { $0.hidden = true } }
    _ = reconcile(&nl2, installed: [x, y, z], markNew: true)
    check(nl2.allRefs[0].isHidden, "移除了但还装着：仍然隐藏")
    _ = reconcile(&nl2, installed: [y, z], markNew: true)
    _ = reconcile(&nl2, installed: [x, y, z], markNew: true)
    check(!nl2.allRefs[0].isHidden && nl2.allRefs[0].isUnopened && nl2.allRefs.map(\.name) == ["X", "Y", "Z"], "移除后卸载再重装：回到原位，带蓝点")
    nl2.updateRefs { if $0.name == "X" { $0.unopened = nil } }
    // 覆盖安装：添加日期变新。版本没变是重装，要显示；版本变了是更新，不动
    func inst(_ n: String, added: Double, version: String) -> InstalledApp {
        InstalledApp(path: "/Applications/\(n).app", bundleID: "t." + n, name: n, added: added, version: version)
    }
    var ov = Layout()
    _ = reconcile(&ov, installed: [inst("P", added: 100, version: "1"), inst("Q", added: 100, version: "1")])
    ov.updateRefs { $0.hidden = true }
    _ = reconcile(&ov, installed: [inst("P", added: 100, version: "1"), inst("Q", added: 100, version: "1")], markNew: true)
    check(ov.allRefs.allSatisfy { $0.isHidden && !$0.isUnopened }, "日期没变：仍然隐藏")
    _ = reconcile(&ov, installed: [inst("P", added: 200, version: "1"), inst("Q", added: 200, version: "2")], markNew: true)
    check(!ov.allRefs[0].isHidden && ov.allRefs[0].isUnopened, "覆盖重装（版本没变）：显示，带蓝点")
    check(ov.allRefs[1].isHidden && !ov.allRefs[1].isUnopened && ov.allRefs[1].version == "2", "更新（版本变了）：仍然隐藏，记下新版本")
    _ = reconcile(&ov, installed: [inst("P", added: 200, version: "1"), inst("Q", added: 300, version: "2")], markNew: true)
    check(!ov.allRefs[1].isHidden, "更新之后再覆盖重装：显示")
    ov.updateRefs { $0.hidden = true; $0.unopened = nil }
    var half = inst("P", added: 400, version: "1"); half.version = nil
    _ = reconcile(&ov, installed: [half, inst("Q", added: 300, version: "2")], markNew: true)
    check(ov.allRefs[0].isHidden && ov.allRefs[0].added == 200, "装到一半（读不到版本）：不记")
    _ = reconcile(&ov, installed: [inst("P", added: 400, version: "1"), inst("Q", added: 300, version: "2")], markNew: true)
    check(!ov.allRefs[0].isHidden && ov.allRefs[0].isUnopened, "装完后识别为重装")
    var legacy = Layout()
    _ = reconcile(&legacy, installed: [app("L")])
    legacy.updateRefs { $0.hidden = true; $0.added = nil }
    _ = reconcile(&legacy, installed: [inst("L", added: 500, version: "1")], markNew: true)
    check(legacy.allRefs[0].isHidden && legacy.allRefs[0].added == 500, "旧布局没有日期：先记下，不当重装")
    let enc = try! JSONEncoder().encode(nl2), dec = try! JSONDecoder().decode(Layout.self, from: enc)
    check(dec == nl2 && !String(decoding: try! JSONEncoder().encode(nl3), as: UTF8.self).contains("unopened"), "标记能存取，没有时不写字段")
    var d = Layout()
    let dup = [app("D1", id: "same"), app("D2", id: "same"), InstalledApp(path: "/A/S.app", bundleID: nil, name: "S")]
    _ = reconcile(&d, installed: dup)
    let d0 = d
    r = reconcile(&d, installed: dup)
    check(d == d0 && r.count == 3 && d.allRefs.allSatisfy { r[$0.id]?.path == $0.path }, "重复 ID、无 ID 稳定")
    // 隐藏：反复扫描不影响别的位置，不产生空白页
    var hl = Layout()
    let hApps = (0..<71).map { app(String(format: "H%02d", $0)) }
    _ = reconcile(&hl, installed: hApps)
    let full = hl
    hl.updateRefs { if $0.name == "H03" || $0.name == "H70" { $0.hidden = true } }
    _ = reconcile(&hl, installed: hApps)
    let once = hl
    _ = reconcile(&hl, installed: hApps)
    check(hl == once && hl.pages.count == 2, "隐藏后重扫稳定，末页不留空白 \(hl.pages.map(\.count))")
    hl.updateRefs { $0.hidden = nil }
    _ = reconcile(&hl, installed: hApps)
    check(hl.allRefs.map(\.id) == full.allRefs.map(\.id) && hl.pages.map(\.count) == [35, 35, 1], "取消隐藏回到原位")
    let old = try! JSONDecoder().decode(AppRef.self, from: Data("{\"id\":\"\(UUID())\",\"path\":\"/A\",\"name\":\"A\"}".utf8))
    check(!old.isHidden, "旧数据没有 hidden 字段也能读")
    // 文件夹命名
    func cat(_ c: String?) -> InstalledApp { InstalledApp(path: "/A", bundleID: nil, name: "A", category: c) }
    check(FolderName.suggest(target: cat("public.app-category.productivity"), dragged: cat("public.app-category.music")) == "效率", "用被叠放的类别")
    check(FolderName.suggest(target: cat(nil), dragged: cat("public.app-category.music")) == "音乐", "没有则用拖来的")
    check(FolderName.suggest(target: cat("public.app-category.board-games"), dragged: nil) == "游戏", "游戏子类")
    check(FolderName.suggest(target: cat("xx"), dragged: cat(nil)) == "未命名", "都没有")
    // 搜索
    let s = [("wx", InstalledApp(path: "/A/WeChat.app", bundleID: nil, name: "微信", aliases: ["WeChat"])),
             ("ym", InstalledApp(path: "/A/Music.app", bundleID: nil, name: "QQ音乐", aliases: ["QQMusic"])),
             ("vs", InstalledApp(path: "/A/Visual Studio Code.app", bundleID: nil, name: "Visual Studio Code")),
             ("cal", InstalledApp(path: "/A/Calendar.app", bundleID: nil, name: "日历", aliases: ["Calendar"]))]
    for (q, e) in [("wx", "wx"), ("weixin", "wx"), ("wei xin", "wx"), ("wechat", "wx"), ("微", "wx"), ("WX", "wx"), ("yinyue", "ym"),
                   ("qqyy", "ym"), ("vsc", "vs"), ("studio", "vs"), ("rili", "cal"), ("rl", "cal"), ("calen", "cal")] {
        check(Search.run(q, in: s).first == e, "搜索 \(q) → \(Search.run(q, in: s))")
    }
    check(Search.run("  ", in: s).isEmpty && Search.run("zzz", in: s).isEmpty, "空查询 / 无结果")
    // 存储
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DeckfoldCheck-" + UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let st = Store(dir: dir)
    if case .missing = st.load() {} else { check(false, "首次应为 missing") }
    try! st.save(before)
    if case .loaded(let got) = Store(dir: dir).load() { check(got == before, "读回一致") } else { check(false, "读回") }
    try! st.save(mm)
    check(st.backups().count == 1 && st.read(st.backups()[0]) == before, "自动备份")
    try! Data("{broken".utf8).write(to: st.file)
    if case .recovered(let got, _) = Store(dir: dir).load() { check(got == before, "损坏后从备份恢复") } else { check(false, "损坏恢复") }
    let files = try! FileManager.default.contentsOfDirectory(atPath: dir.path)
    check(files.contains { $0.hasPrefix("layout.corrupt-") }, "损坏文件已另存")
    let future = Data("{\"version\":99,\"pages\":[]}".utf8)
    try! future.write(to: st.file)
    let fs = Store(dir: dir)
    if case .unreadable = fs.load() {} else { check(false, "未来版本应拒绝") }
    try! fs.save(before)
    check((try? Data(contentsOf: fs.file)) == future, "未来版本不被覆盖")
}

func wallpaperChecks() {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DeckfoldWP-" + UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: dir) }
    let fm = FileManager.default, id = UUID().uuidString, other = UUID().uuidString
    for d in ["Store", "aerials/videos"] { try! fm.createDirectory(at: dir.appendingPathComponent(d), withIntermediateDirectories: true) }
    for i in [id, other] { try! Data([1]).write(to: dir.appendingPathComponent("aerials/videos/\(i).mov")) }
    func entry(_ i: String, _ provider: String = "com.apple.wallpaper.choice.aerials") -> [String: Any] {
        let c = try! PropertyListSerialization.data(fromPropertyList: ["assetID": i], format: .binary, options: 0)
        return ["Desktop": ["Content": ["Choices": [["Provider": provider, "Configuration": c]]]]]
    }
    func resolve(_ root: [String: Any], api: String = "/System/Library/CoreServices/DefaultDesktop.heic", display: String? = "D1") -> String? {
        try! PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0).write(to: dir.appendingPathComponent("Store/Index.plist"))
        return WallpaperSource.resolve(apiURL: URL(fileURLWithPath: api), displayUUID: display, support: dir, system: dir)?.url.lastPathComponent
    }
    let all: [String: Any] = ["AllSpacesAndDisplays": entry(id), "Displays": [String: Any](), "Spaces": [String: Any]()]
    check(resolve(all) == id + ".mov", "航拍壁纸找到视频")
    var two = all; two["Displays"] = ["D1": entry(other)]
    check(resolve(two) == other + ".mov" && resolve(two, display: "D2") == id + ".mov", "分屏壁纸各自对应")
    check(resolve(all, api: "/bin/ls") == "ls", "普通图片直接用系统给的")
    var sp = all; sp["Spaces"] = ["S": entry(other)]
    check(resolve(sp) == nil, "分 Space 壁纸不乱猜")
    check(resolve(["AllSpacesAndDisplays": entry("../../x")]) == nil, "异常 assetID 不采用")
    check(resolve(["AllSpacesAndDisplays": entry(id, "com.apple.wallpaper.choice.sonoma")]) == nil, "不认识的类型退回毛玻璃")

    // 做一次，之后直接用；换壁纸才重做
    func picture(_ n: String) -> WallpaperSource {
        let ctx = CGContext(data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let u = dir.appendingPathComponent(n)
        let d = CGImageDestinationCreateWithURL(u as CFURL, "public.png" as CFString, 1, nil)!
        CGImageDestinationAddImage(d, ctx.makeImage()!, nil); CGImageDestinationFinalize(d)
        return .image(u)
    }
    let size = CGSize(width: 200, height: 100)
    func settle() { RunLoop.main.run(until: Date().addingTimeInterval(0.8)) }
    let (a, b) = (picture("a.png"), picture("b.png"))
    let w = Wallpaper()
    w.update(1, a, size); settle()
    check(w.rendered == 1 && w.hasImage(1), "首次生成")
    for _ in 0..<20 { w.update(1, a, size) }; settle()
    check(w.rendered == 1, "壁纸没变不重做")
    w.update(1, b, size); settle()
    check(w.rendered == 2 && w.hasImage(1), "换壁纸后重做")
    w.update(1, b, CGSize(width: 300, height: 100)); settle()
    check(w.rendered == 3, "屏幕尺寸变了重做")
    w.update(1, nil, size)
    check(!w.hasImage(1), "不支持的壁纸退回毛玻璃，不留旧图")
}

func servicesChecks() {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("DeckfoldBS-" + UUID().uuidString)
    let fm = FileManager.default
    try! fm.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: dir) }
    func plist(_ name: String, _ p: [String: Any]) {
        try! PropertyListSerialization.data(fromPropertyList: p, format: .xml, options: 0).write(to: dir.appendingPathComponent(name + ".plist"))
    }
    plist("com.example.remote.helper", ["Label": "com.example.remote.helper", "ProgramArguments": ["/Applications/Remote.app/Contents/Helpers/Remote_Helper"]])
    plist("com.example.remote.agent", ["Label": "com.example.remote.agent", "Program": "/Applications/Remote.app/Contents/MacOS/agent"])
    plist("com.vendor.assoc", ["Label": "com.vendor.assoc", "Program": "/Library/Vendor/updater", "AssociatedBundleIdentifiers": ["com.vendor.word"]])
    plist("com.microsoft.autoupdate", ["Label": "com.microsoft.autoupdate", "Program": "/Library/Application Support/Microsoft/MAU/agent"])
    plist("com.other.prefix", ["Label": "com.other.prefix", "Program": "/Applications/RemoteX.app/Contents/MacOS/x"])
    try! Data("not a plist".utf8).write(to: dir.appendingPathComponent("broken.plist"))
    let d = [dir.path]
    check(BackgroundServices.find(appPath: "/Applications/Remote.app", bundleID: "com.example.remoteapp", dirs: d) == ["com.example.remote.agent", "com.example.remote.helper"], "指向 App 内部的服务")
    check(BackgroundServices.find(appPath: "/Applications/Word.app", bundleID: "com.vendor.word", dirs: d) == ["com.vendor.assoc"], "声明属于这个 App 的服务")
    check(BackgroundServices.find(appPath: "/Applications/Microsoft Word.app", bundleID: "com.microsoft.Word", dirs: d).isEmpty, "不按厂商前缀猜")
    check(BackgroundServices.find(appPath: "/Applications/Plain.app", bundleID: nil, dirs: d + ["/nonexistent"]).isEmpty, "没有服务、目录不存在、坏文件都不出错")
}

/// 在临时目录里真的安装 / 更新 / 卸载一个 App，验证监听 → 扫描 → 布局 整条链路。
func watcherChecks() {
    let root = FileManager.default.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent("DeckfoldW-" + UUID().uuidString)
    let fm = FileManager.default
    defer { try? fm.removeItem(at: root) }
    func install(_ n: String) {
        let c = root.appendingPathComponent("\(n).app/Contents")
        try! fm.createDirectory(at: c, withIntermediateDirectories: true)
        let p: [String: Any] = ["CFBundleIdentifier": "t." + n, "CFBundleName": n]
        try! PropertyListSerialization.data(fromPropertyList: p, format: .xml, options: 0).write(to: c.appendingPathComponent("Info.plist"))
    }
    install("One")
    let scan = { Scanner.scan(roots: [root.path]) }
    let model = AppModel(installed: scan())
    var fired = 0
    let w = AppWatcher([root.path]) { fired += 1; model.rescanned(scan()) }
    func wait(_ ok: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(8)
        while Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.1)); if ok() { return true } }
        return false
    }
    RunLoop.main.run(until: Date().addingTimeInterval(2))
    let t = Date()
    install("Two")
    check(wait { model.resolved.count == 2 }, "安装后自动出现")
    print(String(format: "  安装 → 列表更新 %.1fs", Date().timeIntervalSince(t)))
    RunLoop.main.run(until: Date().addingTimeInterval(3))
    let quiet = fired
    for i in 0..<60 { // 连续写 6 秒
        try! Data("x".utf8).write(to: root.appendingPathComponent("Two.app/Contents/f\(i)"))
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
    }
    RunLoop.main.run(until: Date().addingTimeInterval(3))
    print("  连续写入 60 次 → 通知 \(fired - quiet) 次")
    check((1...5).contains(fired - quiet), "连续写入被合并")
    let idle = fired
    RunLoop.main.run(until: Date().addingTimeInterval(4))
    check(fired == idle, "没有变化时不通知")
    let before = model.layout, n = fired
    try! fm.setAttributes([.modificationDate: Date().addingTimeInterval(60)], ofItemAtPath: root.appendingPathComponent("Two.app/Contents/Info.plist").path)
    try! Data("x".utf8).write(to: root.appendingPathComponent("Two.app/Contents/x"))
    check(wait { fired > n } && model.layout == before && model.resolved.values.contains { $0.stamp > Date().timeIntervalSince1970 + 30 }, "更新后刷新图标版本，位置不变")
    try! fm.removeItem(at: root.appendingPathComponent("Two.app"))
    check(wait { model.resolved.count == 1 } && model.layout == before, "卸载后隐藏、位置保留")
    install("Two")
    check(wait { model.resolved.count == 2 } && model.layout == before, "重装后回到原位")
    withExtendedLifetime(w) {}
}

func live() {
    let t = Date()
    let installed = Scanner.scan()
    print("扫描 \(installed.count) 个，\(Int(Date().timeIntervalSince(t) * 1000))ms；无 bundle ID \(installed.filter { $0.bundleID == nil }.count) 个")
    print("Safari:", installed.filter { $0.bundleID == "com.apple.Safari" }.map(\.path))
    guard let db = LaunchpadImporter.defaultDatabase else { check(false, "没有旧数据库"); return }
    do {
        let r = try LaunchpadImporter.load(db, installed: installed)
        print(r.report)
        var l = r.layout
        let importedCount = Set(l.allRefs.map(\.id))
        let res = reconcile(&l, installed: installed)
        check(res.count == installed.count, "每个 App 恰好出现一次：\(res.count)/\(installed.count)")
        check(Set(res.values.map(\.path)).count == installed.count, "没有 App 被引用两次")
        print("各页可见：", l.visiblePages(Set(res.keys)).map(\.count))
        print("旧布局没有、追加到末页：", l.allRefs.filter { !importedCount.contains($0.id) }.map(\.name))
        for case .folder(let f) in l.pages.joined() { print("  [\(f.name)] \(f.apps.filter { res[$0.id] != nil }.count)/\(f.apps.count)") }
    } catch { check(false, error.localizedDescription) }
}
