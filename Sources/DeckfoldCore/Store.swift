import Foundation

public final class Store {
    public enum LoadResult {
        case loaded(Layout)
        case missing
        case recovered(Layout, String)   // 原文件损坏，已另存，从备份恢复
        case corrupt(String)             // 原文件损坏，已另存，也没有可用备份
        case unreadable(String)          // 读不到或版本更新：本次不写盘，保护原文件
    }

    public let dir: URL
    public private(set) var readOnly = false
    private let fm = FileManager.default
    private var lastData: Data?
    private let keep = 30
    private let backupInterval: TimeInterval = 600

    public var file: URL { dir.appendingPathComponent("layout.json") }
    public var backupDir: URL { dir.appendingPathComponent("backups") }

    public static var defaultDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Deckfold")
    }
    public init(dir: URL = Store.defaultDir) { self.dir = dir }

    public func load() -> LoadResult {
        guard fm.fileExists(atPath: file.path) else {
            // 主文件没了但有备份：从备份恢复，不当成首次启动
            if let l = newestBackup() { return .recovered(l, L("layout.json 不见了，已从最近的备份恢复。")) }
            return .missing
        }
        let data: Data
        do { data = try Data(contentsOf: file) } catch {
            readOnly = true
            return .unreadable(L("读不到 layout.json：%@\n本次的改动不会保存。", error.localizedDescription))
        }
        struct Probe: Decodable { var version: Int }
        if let p = try? JSONDecoder().decode(Probe.self, from: data), p.version > Layout.currentVersion {
            readOnly = true
            return .unreadable(L("layout.json 来自更新版本的 Deckfold，本次的改动不会保存。"))
        }
        if let l = try? JSONDecoder().decode(Layout.self, from: data) { lastData = data; return .loaded(l) }
        let aside = dir.appendingPathComponent("layout.corrupt-\(Self.stamp()).json")
        do { try fm.moveItem(at: file, to: aside) } catch {
            readOnly = true
            return .unreadable(L("layout.json 已损坏且无法另存，本次的改动不会保存。"))
        }
        let note = L("layout.json 已损坏，原文件另存为 %@。", aside.lastPathComponent)
        if let l = newestBackup() { return .recovered(l, note + L("已从最近的备份恢复。")) }
        return .corrupt(note)
    }

    public func save(_ layout: Layout) throws {
        guard !readOnly else { return }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try enc.encode(layout)
        guard data != lastData else { return }
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        if let newest = backups().first.flatMap({ Self.date($0) }) {
            if Date().timeIntervalSince(newest) > backupInterval { try backup() }
        } else { try backup() }
        try data.write(to: file, options: .atomic)
        lastData = data
    }

    /// 立即备份当前 layout.json。导入和恢复之前必须成功，所以会抛错。
    public func backup() throws {
        guard fm.fileExists(atPath: file.path) else { return }
        try fm.createDirectory(at: backupDir, withIntermediateDirectories: true)
        let to = backupDir.appendingPathComponent("layout-\(Self.stamp()).json")
        guard !fm.fileExists(atPath: to.path) else { return }
        try fm.copyItem(at: file, to: to)
        for old in backups().dropFirst(keep) { try? fm.removeItem(at: old) }
    }

    /// 新的在前。
    public func backups() -> [URL] {
        ((try? fm.contentsOfDirectory(at: backupDir, includingPropertiesForKeys: nil)) ?? [])
            .filter { Self.date($0) != nil }
            .sorted { $0.lastPathComponent > $1.lastPathComponent }
    }

    public func read(_ backup: URL) -> Layout? {
        (try? Data(contentsOf: backup)).flatMap { try? JSONDecoder().decode(Layout.self, from: $0) }
    }

    private func newestBackup() -> Layout? { backups().lazy.compactMap { self.read($0) }.first }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyyMMdd-HHmmss-SSS"
        return f
    }()
    private static func stamp() -> String { formatter.string(from: Date()) }
    public static func date(_ url: URL) -> Date? {
        let n = url.deletingPathExtension().lastPathComponent
        return n.hasPrefix("layout-") ? formatter.date(from: String(n.dropFirst(7))) : nil
    }
}
