import Foundation

/// 界面文字。key 就是中文原文；其他语言在 Resources/<语言>.lproj/Localizable.strings。
/// 没有打包成 .app 时（自检）直接返回中文。
public func L(_ key: String, _ args: CVarArg...) -> String {
    let f = Bundle.main.localizedString(forKey: key, value: key, table: nil)
    return args.isEmpty ? f : String(format: f, arguments: args)
}
