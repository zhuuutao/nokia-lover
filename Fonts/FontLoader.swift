import Foundation
import CoreText
import UIKit

/// FontLoader 用于在运行时注册 .ttf / .otf 字体文件
/// 可选打印详细信息（默认 false，只输出成功/失败）
enum FontLoader {

    /// 注册字体文件（从 Bundle 内加载）
    ///
    /// - Parameters:
    ///   - filename: 字体文件名（例如 "NISC18030.ttf"）
    ///   - fileExtension: 文件扩展名（默认 "ttf"）
    ///   - printDetails: 是否打印详细字体信息（默认 false）
    ///
    /// - Returns: 已注册字体的 PostScript 名称数组
    @discardableResult
    static func registerFont(filename: String,
                             fileExtension: String = "ttf",
                             printDetails: Bool = false) -> [String] {
        var postScriptNames: [String] = []

        // 查找字体资源路径
        guard let url = Bundle.main.url(forResource: filename.replacingOccurrences(of: ".\(fileExtension)", with: ""),
                                        withExtension: fileExtension) else {
            print("❌ Font file not found in bundle: \(filename)")
            return postScriptNames
        }

        // 获取字体描述符，读取内部 PostScript 名称与 family
        if let descs = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor] {
            for desc in descs {
                if let ps = CTFontDescriptorCopyAttribute(desc, kCTFontNameAttribute) as? String {
                    postScriptNames.append(ps)
                }
                if printDetails,
                   let fam = CTFontDescriptorCopyAttribute(desc, kCTFontFamilyNameAttribute) as? String {
                    print("ℹ️ Font family = \(fam)")
                }
            }
        }

        // 注册字体
        var error: Unmanaged<CFError>?
        let success = CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error)
        if !success {
            if let e = error?.takeRetainedValue() {
                print("❌ 注册字体失败：\(filename)\n   ↳ \(e.localizedDescription)")
            } else {
                print("❌ 注册字体失败：\(filename)（未知错误）")
            }
        } else {
            print("✅ 已注册字体：\(filename)")
        }

        // 打印内部名称
        if !postScriptNames.isEmpty {
            print("✅ 字体内部 PostScript 名称：\(postScriptNames)")
        } else {
            print("⚠️ 未检测到内部 PostScript 名称，可能 Info.plist 配置错误或字体未被打包。")
        }

        // 可选打印所有字体族（调试用）
        if printDetails {
            print("\n📘 当前系统可用字体（部分）：")
            for family in UIFont.familyNames.sorted() {
                let names = UIFont.fontNames(forFamilyName: family)
                print("  \(family): \(names)")
            }
        }

        return postScriptNames
    }
}
