import Foundation

/// 界面文字都走 L()；每个 key 都有英文；格式符一致；没有多余的翻译。
func l10nChecks() {
    let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    let en = NSDictionary(contentsOf: root.appendingPathComponent("Resources/en.lproj/Localizable.strings")) as? [String: String] ?? [:]
    check(!en.isEmpty, "读到英文翻译")
    var used = Set<String>()
    let call = try! NSRegularExpression(pattern: #"L\("((?:[^"\\]|\\.)*)""#)
    let literal = try! NSRegularExpression(pattern: #""(?:[^"\\]|\\.)*[一-龥](?:[^"\\]|\\.)*""#)
    for dir in ["Sources/DeckfoldCore", "Sources/DeckfoldUI"] {
        for f in try! FileManager.default.contentsOfDirectory(at: root.appendingPathComponent(dir), includingPropertiesForKeys: nil) {
            for (n, raw) in try! String(contentsOf: f).components(separatedBy: "\n").enumerated() {
                let line = raw.range(of: #"(^|\s)//"#, options: .regularExpression).map { String(raw[..<$0.lowerBound]) } ?? raw
                let all = NSRange(line.startIndex..., in: line)
                let keys = call.matches(in: line, range: all).map { String(line[Range($0.range(at: 1), in: line)!]) }
                used.formUnion(keys.map { $0.replacingOccurrences(of: "\\n", with: "\n") })
                let table = f.lastPathComponent == "FolderName.swift"
                for m in literal.matches(in: line, range: all) {
                    let s = String(line[Range(m.range, in: line)!].dropFirst().dropLast())
                    if table { used.insert(s) }
                    let ok = keys.contains(s) || table || ["Search.swift", "Language.swift"].contains(f.lastPathComponent) || line.contains("NSLog")
                        || line.contains("已导入") || line.contains("没有匹配上") // 只写日志
                    check(ok, "没走 L()：\(f.lastPathComponent):\(n + 1) \(s)")
                }
            }
        }
    }
    func specs(_ s: String) -> [String] { s.components(separatedBy: "%").dropFirst().map { String($0.prefix(1)) } }
    for k in used.sorted() {
        guard let v = en[k] else { check(false, "缺英文：\(k)"); continue }
        check(specs(k) == specs(v) && v.range(of: "[一-龥]", options: .regularExpression) == nil, "翻译有误：\(k) → \(v)")
    }
    for k in en.keys where !used.contains(k) { check(false, "多余的翻译：\(k)") }
    print("  \(used.count) 条界面文字")
}
