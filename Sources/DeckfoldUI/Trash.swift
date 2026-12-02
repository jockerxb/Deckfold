import AppKit
import DeckfoldCore

/// 把 App 移到废纸篓。只是移动，用户自己清空废纸篓才会真的删除。
public enum Trash {
    /// 系统自带的（系统保护着，本来也删不掉）和 Deckfold 自己不提供这个选项。
    public static func canTrash(_ app: InstalledApp) -> Bool {
        let p = URL(fileURLWithPath: app.path).resolvingSymlinksInPath().path
        return !p.hasPrefix("/System/") && app.bundleID != Bundle.main.bundleIdentifier && p != Bundle.main.bundlePath
    }

    public static func isRunning(_ app: InstalledApp) -> Bool {
        let p = URL(fileURLWithPath: app.path).resolvingSymlinksInPath().path
        return NSWorkspace.shared.runningApplications.contains { $0.bundleURL?.resolvingSymlinksInPath().path == p }
    }

    /// 和访达一样移到废纸篓：需要管理员权限的由系统弹框。完成后在主线程回调，返回放在废纸篓里的位置。
    public static func move(_ app: InstalledApp, done: @escaping (Result<URL, Error>) -> Void) {
        let url = URL(fileURLWithPath: app.path)
        NSWorkspace.shared.recycle([url]) { moved, error in
            DispatchQueue.main.async {
                if let to = moved[url] { done(.success(to)) }
                else { done(.failure(error ?? CocoaError(.fileWriteUnknown))) }
            }
        }
    }
}
