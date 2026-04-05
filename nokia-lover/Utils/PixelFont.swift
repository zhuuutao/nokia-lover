import SwiftUI
import UIKit

// 全局像素字体修饰符（唯一处）
extension View {
    /// 使用中文像素点阵字体；优先 GB18030Bitmap，备选 NISC18030。
    /// 注意：点阵字体不支持粗细，忽略 weight 以避免系统警告。
    func pixelFont(size: CGFloat, weight: Font.Weight = .regular) -> some View {
        let candidates = ["GB18030Bitmap", "NISC18030"]
        for name in candidates {
            if UIFont(name: name, size: size) != nil {
                return self.font(.custom(name, size: size)) // 不要 .weight(...)
            }
        }
        // 兜底：系统等宽体
        return self.font(.system(size: size, design: .monospaced))
    }
}
