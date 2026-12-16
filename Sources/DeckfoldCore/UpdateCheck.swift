import Foundation

/// 手动检查更新：只在用户点按钮时读一次 GitHub 上最新的 Release，不下载、不自动安装。
public enum UpdateCheck {
    public static let latestAPI = URL(string: "https://api.github.com/repos/jockerxb/Deckfold-Launchpad/releases/latest")!
    public static let releasesPage = URL(string: "https://github.com/jockerxb/Deckfold-Launchpad/releases/latest")!

    public enum Result: Equatable {
        case upToDate
        case newer(version: String, page: URL)
        case failed(String)
    }

    /// 按数字逐段比较，忽略开头的 v："v0.10" > "0.9"。
    public static func isNewer(_ remote: String, than local: String) -> Bool {
        func parts(_ s: String) -> [Int] {
            let t = s.hasPrefix("v") || s.hasPrefix("V") ? String(s.dropFirst()) : s
            return t.split(separator: ".").map { Int($0.prefix { $0.isNumber }) ?? 0 }
        }
        let a = parts(remote), b = parts(local)
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0, y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }

    /// 解析 GitHub 返回的最新 Release。
    public static func parse(_ data: Data, current: String) -> Result {
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = obj["tag_name"] as? String else { return .failed(L("没有读到版本信息")) }
        let page = (obj["html_url"] as? String).flatMap(URL.init(string:)) ?? releasesPage
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        return isNewer(tag, than: current) ? .newer(version: version, page: page) : .upToDate
    }

    public static func run(current: String, session: URLSession = .shared, done: @escaping (Result) -> Void) {
        var req = URLRequest(url: latestAPI, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("Deckfold", forHTTPHeaderField: "User-Agent")
        session.dataTask(with: req) { data, resp, err in
            let r: Result
            if let err { r = .failed(err.localizedDescription) }
            else if let code = (resp as? HTTPURLResponse)?.statusCode, code != 200 { r = .failed(L("服务器返回 %d", code)) }
            else { r = parse(data ?? Data(), current: current) }
            DispatchQueue.main.async { done(r) }
        }.resume()
    }
}
