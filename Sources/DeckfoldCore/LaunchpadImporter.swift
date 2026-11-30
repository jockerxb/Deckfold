import Foundation
import SQLite3

public struct ImportResult {
    public var layout: Layout
    public var folders: Int
    public var matched: Int
    public var unmatched: [String]   // 旧布局里有、现在找不到的
    public var report: String {
        var s = "已导入 \(matched) 个 App，\(folders) 个文件夹。"
        if !unmatched.isEmpty { s += "\n\n没有匹配上（\(unmatched.count) 个）：\n" + unmatched.map { "· " + $0 }.joined(separator: "\n") }
        return s
    }
}

public enum LaunchpadImporter {
    public struct Failure: LocalizedError {
        public var errorDescription: String?
        public init(errorDescription: String?) { self.errorDescription = errorDescription }
    }

    public static var defaultDatabase: URL? {
        var buf = [CChar](repeating: 0, count: Int(PATH_MAX))
        guard confstr(_CS_DARWIN_USER_DIR, &buf, buf.count) > 0 else { return nil }
        return URL(fileURLWithPath: String(cString: buf)).appendingPathComponent("com.apple.dock.launchpad/db/db")
    }

    public static func load(_ source: URL, installed: [InstalledApp]) throws -> ImportResult {
        // 只在临时副本上操作：带 WAL 的库即使只读打开也会写 -shm
        let fm = FileManager.default
        let tmp = fm.temporaryDirectory.appendingPathComponent("Deckfold-" + UUID().uuidString)
        try fm.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tmp) }
        for suffix in ["", "-wal"] {
            let s = URL(fileURLWithPath: source.path + suffix)
            guard suffix.isEmpty || fm.fileExists(atPath: s.path) else { continue }
            let d = tmp.appendingPathComponent("db" + suffix)
            try fm.copyItem(at: s, to: d)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: d.path)
        }
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open(tmp.appendingPathComponent("db").path, &db) == SQLITE_OK else {
            throw Failure(errorDescription: L("无法打开旧 Launchpad 数据库"))
        }

        func rows(_ sql: String, _ body: (OpaquePointer) -> Void) throws {
            var st: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &st, nil) == SQLITE_OK, let st else {
                throw Failure(errorDescription: L("旧 Launchpad 数据库格式不认识：") + String(cString: sqlite3_errmsg(db)))
            }
            defer { sqlite3_finalize(st) }
            var rc = sqlite3_step(st)
            while rc == SQLITE_ROW { body(st); rc = sqlite3_step(st) }
            guard rc == SQLITE_DONE else {
                throw Failure(errorDescription: L("读取旧 Launchpad 数据库失败：") + String(cString: sqlite3_errmsg(db)))
            }
        }
        func text(_ st: OpaquePointer, _ i: Int32) -> String { sqlite3_column_text(st, i).map { String(cString: $0) } ?? "" }

        struct Node { var id: Int; var type: Int; var uuid: String }
        struct Entry { var title: String; var bundleID: String; var path: String? }
        var root = 1
        var children: [Int: [Node]] = [:], apps: [Int: Entry] = [:], titles: [Int: String] = [:]
        try rows("SELECT value FROM dbinfo WHERE key='launchpad_root'") { root = Int(text($0, 0)) ?? 1 }
        try rows("SELECT rowid,type,parent_id,uuid FROM items ORDER BY parent_id,ordering,rowid") {
            let n = Node(id: Int(sqlite3_column_int64($0, 0)), type: Int(sqlite3_column_int64($0, 1)), uuid: text($0, 3))
            children[Int(sqlite3_column_int64($0, 2)), default: []].append(n)
        }
        try rows("SELECT item_id,title,bundleid,bookmark FROM apps") {
            var path: String?
            if let b = sqlite3_column_blob($0, 3) {
                let data = Data(bytes: b, count: Int(sqlite3_column_bytes($0, 3)))
                path = URL.resourceValues(forKeys: [.pathKey], fromBookmarkData: data)?.path
            }
            apps[Int(sqlite3_column_int64($0, 0))] = Entry(title: text($0, 1), bundleID: text($0, 2), path: path)
        }
        try rows("SELECT item_id,title FROM groups") { titles[Int(sqlite3_column_int64($0, 0))] = text($0, 1) }

        // 先全部按路径匹配，再按 ID，最后按名称，避免副本互相抢
        var free = Dictionary(installed.map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
        var match: [Int: InstalledApp] = [:]
        let order = apps.keys.sorted()
        for id in order { if let p = apps[id]!.path, let a = free[p] { match[id] = a; free[p] = nil } }
        for id in order where match[id] == nil {
            let c = free.values.filter { $0.bundleID != nil && $0.bundleID == apps[id]!.bundleID }
            if c.count == 1 { match[id] = c[0]; free[c[0].path] = nil }
        }
        for id in order where match[id] == nil {
            let t = apps[id]!.title
            let c = free.values.filter { $0.name == t || ($0.path as NSString).lastPathComponent == t + ".app" }
            if c.count == 1 { match[id] = c[0]; free[c[0].path] = nil }
        }
        let matchedIDs = Set(match.values.compactMap(\.bundleID))
        // 计数放在引用类型里：局部 var 被嵌套函数捕获时，Swift 5.10 会误判它恒为 0，优化后导入必然失败
        final class Tally { var unmatched: [String] = []; var matched = 0; var folders = 0 }
        let tally = Tally()

        func ref(_ id: Int) -> AppRef? {
            guard let e = apps[id] else { return nil }
            if let a = match[id] {
                tally.matched += 1
                return AppRef(bundleID: a.bundleID, path: a.path, name: a.name)
            }
            tally.unmatched.append(e.title)
            if matchedIDs.contains(e.bundleID) { return nil } // 同一 App 的重复旧记录
            // 留作隐藏项，重装后回到原位
            return AppRef(bundleID: e.bundleID.contains(".") ? e.bundleID : nil,
                          path: e.path ?? "/Applications/\(e.title).app", name: e.title)
        }

        var pages: [[Item]] = []
        for page in children[root] ?? [] where page.type == 3 && !page.uuid.hasPrefix("HOLDINGPAGE") {
            var items: [Item] = []
            for n in children[page.id] ?? [] {
                if n.type == 4, let r = ref(n.id) { items.append(.app(r)) }
                if n.type == 2 {
                    let content = (children[n.id] ?? []).filter { $0.type == 3 && !$0.uuid.hasPrefix("HOLDINGPAGE") }
                        .flatMap { children[$0.id] ?? [] }.filter { $0.type == 4 }.compactMap { ref($0.id) }
                    if !content.isEmpty {
                        tally.folders += 1
                        let t = (titles[n.id] ?? "").trimmingCharacters(in: .whitespaces)
                        items.append(.folder(Folder(name: t.isEmpty ? L("未命名") : t, apps: content)))
                    }
                }
            }
            pages.append(items)
        }
        guard tally.matched > 0 else { throw Failure(errorDescription: L("旧 Launchpad 数据库里没有可用的布局")) }
        return ImportResult(layout: Layout(pages: pages), folders: tally.folders, matched: tally.matched, unmatched: tally.unmatched)
    }
}
