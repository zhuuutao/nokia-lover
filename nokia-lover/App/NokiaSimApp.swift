import SwiftUI
import UIKit

@main
struct NokiaSimApp: App {
    var body: some Scene {
        WindowGroup {
            NokiaSimView()
                .modifier(_GlobalPixelFont()) // 全局像素字体（优先 GB18030Bitmap）
                .preferredColorScheme(ColorScheme.dark)
        }
    }
}

/// 私有修饰符：为整个 App 树设置像素字体环境
private struct _GlobalPixelFont: ViewModifier {
    func body(content: Content) -> some View {
        if UIFont(name: "GB18030Bitmap", size: 12) != nil {
            return AnyView(content.environment(\.font, .custom("GB18030Bitmap", size: 12)))
        } else if UIFont(name: "NISC18030", size: 12) != nil {
            return AnyView(content.environment(\.font, .custom("NISC18030", size: 12)))
        } else {
            return AnyView(content.environment(\.font, .system(size: 12, design: .monospaced)))
        }
    }
}
