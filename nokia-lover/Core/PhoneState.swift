import Foundation

enum PhonePowerState: Equatable {
    case off
    case home
    case menu
    case app(AppID, level: Int)
}

enum AppID: String, CaseIterable, Identifiable {
    case contacts = "通讯录"
    case messages = "短信"
    case calendar = "日历"
    case settings = "设置"
    case notes    = "备忘录"
    case web      = "网络"
    case music    = "音乐"
    case games    = "游戏"
    case empty    = "—"
    var id: String { rawValue }
}
