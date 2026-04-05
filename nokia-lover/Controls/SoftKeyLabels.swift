import SwiftUI

struct SoftKeyLabels: View {
    let state: PhonePowerState
    var body: some View {
        HStack { Text(leftText); Spacer(); Text(rightText) }
            .font(.system(size: 18, weight: .black, design: .rounded))
            .foregroundStyle(.black)
    }
    private var leftText: String {
        switch state {
        case .off: return ""
        case .home: return "Menu"
        case .menu, .app: return "显示"
        }
    }
    private var rightText: String {
        switch state {
        case .off: return ""
        case .home: return "关闭"
        case .menu, .app: return "退出"
        }
    }
}
