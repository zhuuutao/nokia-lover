import SwiftUI

struct MenuGridView: View {
    let grid: [AppID]

    private let columns = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6)
    ]

    var body: some View {
        VStack(spacing: 8) {
            Text(" ")
                .pixelFont(size: 16)
                .foregroundStyle(.black)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<9, id: \.self) { idx in
                    let app = idx < grid.count ? grid[idx] : .empty
                    ZStack {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.black.opacity(0.15))
                            .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 1))
                            .frame(height: 54)
                        VStack(spacing: 3) {
                            Image(systemName: iconName(for: app))
                                .resizable()
                                .scaledToFit()
                                .frame(height: 18)
                                .foregroundStyle(.black)
                            Text(title(for: app))
                                .pixelFont(size: 12)
                                .foregroundStyle(.black)
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
        }
        .padding(.top, 6)
    }

    private func title(for app: AppID) -> String {
        switch app {
        case .contacts: return "通讯录"
        case .messages: return "短信"
        case .calendar: return "日历"
        case .settings: return "设置"
        case .notes:    return "备忘录"
        case .web:      return "相机"   // ← 改成相机
        case .music:    return "音乐"
        case .games:    return "游戏"
        case .empty:    return "相册"   // ← 第9格相册
        }
    }

    private func iconName(for app: AppID) -> String {
        switch app {
        case .contacts: return "person.2"
        case .messages: return "text.bubble"
        case .calendar: return "calendar"
        case .settings: return "gearshape"
        case .notes:    return "note.text"
        case .web:      return "camera.fill"          // 相机
        case .music:    return "music.note"
        case .games:    return "gamecontroller"
        case .empty:    return "photo.on.rectangle"   // 相册
        }
    }
}
