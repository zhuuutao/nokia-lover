import SwiftUI
import Combine
import AVFoundation
import Photos

// 中键/快门通知（用于相机页触发拍照保存）
let DPadCenterPressed = Notification.Name("DPadCenterPressed")

struct NokiaSimView: View {
    // 状态
    @State private var state: PhonePowerState = .off
    @State private var currentTime = Date()
    @State private var menuFocus: Int = 0 // 0~8

    // App 九宫格（.web 用作 相机；.empty 用作 相册）
    private let grid: [AppID] = [
        .contacts, .messages, .calendar,
        .settings, .notes, .web,
        .music, .games, .empty
    ]
    // 一级→二级可进入的 App
    private let appsWithLevel2: Set<AppID> = [.messages, .notes, .contacts, .empty]

    // 通讯录
    @State private var contacts = [
        "建军", "国华", "玉兰", "海涛", "秀英", "志强", "桂兰", "建华", "艳梅"    ]
    @State private var contactIndex: Int = 0

    // 日历
    @State private var calMonthOffset: Int = 0
    @State private var calSelected: Date = Date()

    // 音乐（假进度）
    @State private var musicPlaying: Bool = false
    @State private var musicProgress: Double = 0.0

    // 计时器
    private let clockTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let musicTimer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    // 尺寸常量（固定尺寸，不随界面切换跳动）
    private let SCREEN_W: CGFloat = 320
    private let SCREEN_H: CGFloat = 240
    private let CONTROL_W: CGFloat = 360
    private let KEY_W: CGFloat = 100
    private let KEY_H: CGFloat = 36
    private let KEY_SP: CGFloat = 8
    private var DPAD_SIZE: CGFloat { KEY_H * 2 + KEY_SP } // 顶边与软键平齐，底边与拨号键平齐

    var body: some View {
        GeometryReader { proxy in
            // Available size
            let availW = proxy.size.width
            let availH = proxy.size.height

            // Horizontal scaling target: tight to screen edges (no side margins)
            let targetWidth = max(availW, 1)
            let scaleByW = targetWidth / CONTROL_W

            // Vertical clamp: allow full height (no extra breathing room)
            let baseHeight: CGFloat =
                10 /*VStack spacing*/ +
                24 /*"NOKIA" approx height*/ +
                6  /*logo top padding*/ +
                SCREEN_H /*yellow screen*/ +
                12 /*gap before controls (approx)*/ +
                DPAD_SIZE + KEY_SP + KEY_H /*controls block height*/ +
                8  /*gap before keypad*/ +
                (38 * 4) /*keypad rows height*/ +
                (6 * 3)  /*keypad row spacings*/ +
                8  /*bottom padding*/

            let maxHeight = availH
            let scaleByH = maxHeight / baseHeight

            // Final scale respects both width and height constraints
            let scale = max(min(scaleByW, scaleByH), 0.5)

            ZStack {
                Color.black.ignoresSafeArea()

                VStack(spacing: 10) {
                    // 顶部 Logo（像素风）
                    Text("𝗡𝗢𝗞𝗜𝗔")
                        .pixelFont(size: 28, weight: .bold)
                        .foregroundStyle(.white.opacity(0.95))
                        .padding(.top, 6)

                    // 黄色屏幕（固定 320×240）
                    ScreenArea(state: state) {
                        screenBody
                    }
                    .frame(width: SCREEN_W, height: SCREEN_H)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(hex: 0xD7DF00))
                            .shadow(color: .black.opacity(0.6), radius: 10, x: 0, y: 6)
                    )

                    // === 底部控制区（上：软键/拨号/方向键/挂断/软键） ===
                    HStack(alignment: .top, spacing: 12) {
                        // 左列：左软键（白线） + 拨号（绿+）
                        VStack(spacing: KEY_SP) {
                            NokiaSoftKey(width: KEY_W, height: KEY_H) {
                                // 左软键：相机=快门；音乐=播放/暂停；其他页面保持原逻辑
                                switch state {
                                case .app(.web, _):
                                    NotificationCenter.default.post(name: DPadCenterPressed, object: nil)
                                case .app(.music, _):
                                    NotificationCenter.default.post(name: Notification.Name("MusicPlayPause"), object: nil)
                                case .off:
                                    state = .home
                                case .home:
                                    state = .menu
                                default:
                                    break
                                }
                            }
                            NokiaActionKey(width: KEY_W, height: KEY_H, color: .green, symbol: "+") {
                                // 拨号：点亮/回到主屏
                                if case .off = state { state = .home } else { state = .home }
                            }
                        }

                        // 中间：方块方向键（带中键，大小与两行键高度一致）
                        NokiaDPad(size: DPAD_SIZE,
                                  onUp: { handleUp() },
                                  onDown: { handleDown() },
                                  onLeft: { handleLeft() },
                                  onRight: { handleRight() },
                                  onCenter: {
                                      // 保留中键为备用快门（如需）
                                      NotificationCenter.default.post(name: DPadCenterPressed, object: nil)
                                  })

                        // 右列：挂断（红−） + 右软键（白线）
                        VStack(spacing: KEY_SP) {
                            NokiaActionKey(width: KEY_W, height: KEY_H, color: .red, symbol: "−") {
                                handleHangup()
                            }
                            NokiaSoftKey(width: KEY_W, height: KEY_H) {
                                // 右软键等价挂断（返回/息屏）
                                handleHangup()
                            }
                        }
                    }
                    .frame(width: CONTROL_W) // 锁定控制区宽度

                    // === 数字键盘最底部（与控制区同宽） ===
                    NokiaKeypad(keyWidth: KEY_W, keyHeight: 38, spacing: 6, onNumber: handleNumberKey)
                        .frame(width: CONTROL_W) // 锁定数字键区宽度
                        .padding(.bottom, 8)
                }
                // 保持内部布局按基准宽度计算，再整体缩放
                .frame(width: CONTROL_W)
                .scaleEffect(scale, anchor: .center)
                // 占满可用区域，居中对齐；由于 scaleByW 基于 (availW - 60)，视觉上会自动留下左右各 ~30pt 边距
                .frame(width: availW, height: availH, alignment: .center)
            }
        }
        .statusBar(hidden: true) // 隐藏系统状态栏
        .onReceive(clockTimer) { currentTime = $0 }
        .onReceive(musicTimer) { _ in
            if musicPlaying, case .app(.music, 1) = state {
                musicProgress = min(musicProgress + 0.02, 1.0)
                if musicProgress >= 1.0 { musicPlaying = false }
            }
        }
    }

    // MARK: - 屏幕内容
    @ViewBuilder private var screenBody: some View {
        switch state {
        case .off:
            // 微微发灰的熄屏覆盖，保持固定尺寸不塌陷
            Rectangle()
                .fill(Color(white: 0.12))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .home:
            // 三段式：上方留白（状态栏占位）/ 中间时间日期 / 下方欢迎文案
            VStack(spacing: 0) {
                Spacer(minLength: 30)

                VStack(spacing: 4) {
                    Text(hanTimeString(currentTime))
                        .pixelFont(size: 28, weight: .bold)
                        .foregroundStyle(.black)

                    let dateStr = hanDateString(currentTime)
                    if let yearEnd = dateStr.firstIndex(of: "年"),
                       let monthEnd = dateStr.firstIndex(of: "月"),
                       let dayEnd = dateStr.firstIndex(of: "日") {

                        let yearPart = String(dateStr[..<yearEnd]) + "年"
                        let monthPart = String(dateStr[dateStr.index(after: yearEnd)..<monthEnd]) + "月"
                        let dayPart = String(dateStr[dateStr.index(after: monthEnd)..<dayEnd]) + "日"

                        VStack(spacing: 2) {
                            Text(yearPart)
                                .pixelFont(size: 24)
                                .foregroundStyle(.black)
                            Text(monthPart + dayPart)
                                .pixelFont(size: 24)
                                .foregroundStyle(.black)
                        }
                    } else {
                        Text(dateStr)
                            .pixelFont(size: 24)
                            .foregroundStyle(.black)
                    }
                }
                .frame(maxHeight: .infinity)
                .multilineTextAlignment(.center)

                VStack(spacing: 4) {
                    Text("中式梦核 有限公司")
                        .pixelFont(size: 24)
                        .foregroundStyle(.black)
                }
                .padding(.bottom, 30)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        case .menu:
            MenuGridView(grid: grid)

        case .app(let app, let level):
            switch app {
            case .contacts:
                if level == 1 {
                    ContactsGridView(contacts: contacts) { idx in
                        contactIndex = idx
                        state = .app(.contacts, level: 2)
                    }
                } else {
                    ContactDetailGridView(name: contacts[contactIndex])
                }

            case .messages:
                if level == 1 { MessagesIntroView() }
                else { PlaceholderView(text: "短信页面") }

            case .calendar:
                CalendarPage(monthOffset: calMonthOffset, selected: calSelected)

            case .settings:
                SettingsPage(ringOn: .constant(true), vibrateOn: .constant(true), powerSave: .constant(false))

            case .web:
                // 相机预览页（带模糊+黄滤镜，左软键或中键触发保存）
                CameraPreviewPage(blurRadius: 6, yellowOpacity: 0.35)

            case .music:
                MusicPage(isPlaying: $musicPlaying, progress: $musicProgress)

            case .games:
                PlaceholderView(text: "游戏…")

            case .notes:
                if level == 1 { PlaceholderView(text: "备忘录一级") }
                else { PlaceholderView(text: "备忘录二级") }

            case .empty:
                // 相册：一级即显示照片网格（与旧占位比例一致）
                AppGalleryGridView()
            }
        }
    }

    // MARK: - 行为逻辑
    private func handleHangup() {
        switch state {
        case .off: break
        case .home: state = .off
        case .menu: state = .home
        case .app(_, let level):
            if level > 1, case .app(let app, _) = state {
                state = .app(app, level: 1)
            } else {
                state = .menu
            }
        }
    }

    private func handleNumberKey(_ n: Int) {
        switch state {
        case .off: break
        case .home:
            if let app = quickApp(for: n) { state = .app(app, level: 1) }
        case .menu:
            let idx = n - 1
            guard (0..<9).contains(idx) else { return }
            let app = grid[idx]
            if app != .empty { state = .app(app, level: 1) }
            else { state = .app(.empty, level: 1) }
        case .app(.music, let level):
            if level == 1, (1...3).contains(n) {
                NotificationCenter.default.post(
                    name: Notification.Name("MusicSelectTrack"),
                    object: nil,
                    userInfo: ["index": n - 1]
                )
            }
        case .app(let app, let level):
            if app == .contacts, level == 1, (1...contacts.count).contains(n) {
                contactIndex = n - 1
                state = .app(.contacts, level: 2)
            } else if level == 1, appsWithLevel2.contains(app) {
                state = .app(app, level: 2)
            }
        }
    }

    private func handleUp() {
        switch state {
        case .app(.contacts, let level):
            guard level == 1 else { return }
            contactIndex = max(contactIndex - 1, 0)
        case .app(.calendar, 1):
            calSelected = Calendar.current.date(byAdding: .day, value: -7, to: calSelected) ?? calSelected
        default: break
        }
    }
    private func handleDown() {
        switch state {
        case .app(.contacts, let level):
            guard level == 1 else { return }
            contactIndex = min(contactIndex + 1, contacts.count - 1)
        case .app(.calendar, 1):
            calSelected = Calendar.current.date(byAdding: .day, value: 7, to: calSelected) ?? calSelected
        default: break
        }
    }
    private func handleLeft() {
        switch state {
        case .app(.calendar, 1): calMonthOffset -= 1
        default: break
        }
    }
    private func handleRight() {
        switch state {
        case .app(.calendar, 1): calMonthOffset += 1
        default: break
        }
    }

    private func quickApp(for number: Int) -> AppID? {
        switch number {
        case 1: return .contacts
        case 2: return .messages
        case 3: return .calendar
        case 4: return .settings
        case 9: return .empty   // 直接进入相册
        default: return nil
        }
    }
}

//
// MARK: - 子视图（像素风控件）
//

/// 棱角方块方向键：四边可点 + 中键
private struct NokiaDPad: View {
    var size: CGFloat
    var onUp: ()->Void
    var onDown: ()->Void
    var onLeft: ()->Void
    var onRight: ()->Void
    var onCenter: ()->Void = {}

    var body: some View {
        ZStack {
            Rectangle()
                .fill(Color.black.opacity(0.9))
                .overlay(Rectangle().stroke(.white.opacity(0.8), lineWidth: 2))
                .clipShape(RoundedRectangle(cornerRadius: 2))
                .frame(width: size, height: size)

            // 四向箭头
            Image(systemName: "arrowtriangle.up.fill").foregroundColor(.white).offset(y: -size*0.33)
            Image(systemName: "arrowtriangle.down.fill").foregroundColor(.white).offset(y:  size*0.33)
            Image(systemName: "arrowtriangle.left.fill").foregroundColor(.white).offset(x: -size*0.33)
            Image(systemName: "arrowtriangle.right.fill").foregroundColor(.white).offset(x:  size*0.33)

            // 中键视觉
            RoundedRectangle(cornerRadius: 2)
                .stroke(.white.opacity(0.7), lineWidth: 1)
                .frame(width: size * 0.34, height: size * 0.34)

            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let t = size * 0.25
                let c = size * 0.34
                Group {
                    // 上下左右区域
                    Rectangle().fill(Color.clear).frame(width: w, height: t).position(x: w/2, y: t/2).contentShape(Rectangle()).onTapGesture { onUp() }
                    Rectangle().fill(Color.clear).frame(width: w, height: t).position(x: w/2, y: h - t/2).contentShape(Rectangle()).onTapGesture { onDown() }
                    Rectangle().fill(Color.clear).frame(width: t, height: h).position(x: t/2, y: h/2).contentShape(Rectangle()).onTapGesture { onLeft() }
                    Rectangle().fill(Color.clear).frame(width: t, height: h).position(x: w - t/2, y: h/2).contentShape(Rectangle()).onTapGesture { onRight() }
                    // 中键
                    Rectangle().fill(Color.clear)
                        .frame(width: c, height: c)
                        .position(x: w/2, y: h/2)
                        .contentShape(Rectangle())
                        .onTapGesture { onCenter() }
                }
            }
        }
        .frame(width: size, height: size)
    }
}

/// 软键：黑底、白边、白色“——”
private struct NokiaSoftKey: View {
    var width: CGFloat
    var height: CGFloat
    var action: ()->Void

    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.black.opacity(0.9))
                .overlay(Rectangle().stroke(.white.opacity(0.4), lineWidth: 1))
                .frame(width: width, height: height)
                .overlay(Text("——").pixelFont(size: 10).foregroundStyle(.white))
        }
        .buttonStyle(.plain)
    }
}

/// 动作键：拨号（绿+）/ 挂断（红−）
private struct NokiaActionKey: View {
    var width: CGFloat
    var height: CGFloat
    var color: Color
    var symbol: String
    var action: ()->Void

    var body: some View {
        Button(action: action) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: width, height: height)
                .overlay(Text(symbol).pixelFont(size: 14).foregroundStyle(.white))
        }
        .buttonStyle(.plain)
    }
}

/// 数字键盘（* # 0~9），放在最底部，与上方控制区同宽
private struct NokiaKeypad: View {
    var keyWidth: CGFloat
    var keyHeight: CGFloat
    var spacing: CGFloat
    var onNumber: (Int)->Void

    private let rows = [
        [1,2,3],
        [4,5,6],
        [7,8,9],
        [-1,0,-2] // -1 = *, -2 = #
    ]

    var body: some View {
        VStack(spacing: spacing) {
            ForEach(0..<rows.count, id:\.self) { r in
                HStack(spacing: spacing) {
                    ForEach(rows[r], id:\.self) { n in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.black.opacity(0.9))
                            .overlay(RoundedRectangle(cornerRadius: 2).stroke(.white.opacity(0.4), lineWidth: 1))
                            .frame(width: keyWidth, height: keyHeight)
                            .overlay(
                                Group {
                                    if n == -1 { Text("*").pixelFont(size: 12).foregroundStyle(.white) }
                                    else if n == -2 { Text("#").pixelFont(size: 12).foregroundStyle(.white) }
                                    else { Text("\(n)").pixelFont(size: 12).foregroundStyle(.white) }
                                }
                            )
                            .onTapGesture {
                                if n >= 0 { onNumber(n) }
                            }
                    }
                }
            }
        }
    }
}

// MARK: - 相册网格：进入就看照片（3列、与原占位卡片同尺寸/间距）
private struct AppGalleryGridView: View {
    @State private var images: [UIImage] = []

    // 3 列 + 6pt 间距，卡片高度 54，与旧占位保持一致
    private let columns = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(images.indices, id: \.self) { idx in
                    Image(uiImage: images[idx])
                        .resizable()
                        .scaledToFill()
                        .frame(height: 54)
                        .clipped()
                        .cornerRadius(2)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 1))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
        }
        .onAppear(perform: loadImages)
    }

    private func loadImages() {
        let fm = FileManager.default
        let dir = fm.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("AppGallery")
        guard let files = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.contentModificationDateKey], options: [.skipsHiddenFiles]) else {
            images = []
            return
        }
        // 常见图片后缀，按修改时间倒序（最新在前）
        let allowed = Set(["jpg","jpeg","png"])
        let filtered = files.filter { allowed.contains($0.pathExtension.lowercased()) }

        // 预取修改时间，避免在排序闭包里嵌套可选与 try
        let dated: [(url: URL, date: Date)] = filtered.map { url in
            let rv = try? url.resourceValues(forKeys: [.contentModificationDateKey])
            let d = rv?.contentModificationDate ?? .distantPast
            return (url, d)
        }

        let sorted = dated.sorted { $0.date > $1.date }.map { $0.url }
        images = sorted.compactMap { UIImage(contentsOfFile: $0.path) }
    }
}



// MARK: - 汉字日期时间格式化函数
private func hanDateString(_ date: Date) -> String {
    let df = DateFormatter()
    df.locale = Locale(identifier: "zh_CN")
    df.dateFormat = "yyyy年MM月dd日 EEEE"
    let raw = df.string(from: date)
    return raw.map { hanDigitMap[String($0)] ?? String($0) }.joined()
}

private func hanTimeString(_ date: Date) -> String {
    let cal = Calendar.current
    let comps = cal.dateComponents([.hour, .minute], from: date)
    let h = comps.hour ?? 0
    let m = comps.minute ?? 0
    let hs = String(format: "%02d", h).map { hanDigitMap[String($0)] ?? String($0) }.joined()
    let ms = String(format: "%02d", m).map { hanDigitMap[String($0)] ?? String($0) }.joined()
    return "\(hs)时\(ms)分"
}

private let hanDigitMap: [String: String] = [
    "0":"零","1":"一","2":"二","3":"三","4":"四",
    "5":"五","6":"六","7":"七","8":"八","9":"九"
]

// MARK: - 通讯录二级：九宫格操作
private struct ContactDetailGridView: View {
    let name: String
    @State private var toast: String?

    private let cols = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
    ]

    // 九宫格条目（你可以随时调整文案和顺序）
    private let items: [GridItemModel] = [
        .init(icon: "phone.fill",              title: "拨号"),
        .init(icon: "text.bubble.fill",        title: "短信"),
        .init(icon: "star.fill",               title: "收藏"),
        .init(icon: "pencil",                  title: "编辑"),
        .init(icon: "trash.fill",              title: "删除"),
        .init(icon: "square.and.arrow.up",     title: "分享"),
        .init(icon: "person.crop.circle.badge.xmark", title: "黑名单"),
        .init(icon: "doc.on.doc",              title: "复制"),
        .init(icon: " ",                title: "更多"),
    ]

    var body: some View {
        VStack(spacing: 8) {
            // 顶部姓名（像素风）
            Text(name)
                .pixelFont(size: 16)
                .foregroundStyle(.black)

            LazyVGrid(columns: cols, spacing: 6) {
                ForEach(items) { item in
                    Button {
                        handleTap(item)
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.black.opacity(0.15))
                                .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 1))
                                .frame(height: 54)

                            VStack(spacing: 3) {
                                Image(systemName: item.icon)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 18)
                                    .foregroundStyle(.black)
                                Text(item.title)
                                    .pixelFont(size: 12)
                                    .foregroundStyle(.black)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
        }
        .overlay(alignment: .bottom) {
            if let tip = toast {
                Text(tip)
                    .pixelFont(size: 12)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.6))
                    .foregroundStyle(.white)
                    .cornerRadius(6)
                    .padding(.bottom, 6)
            }
        }
    }

    private func handleTap(_ item: GridItemModel) {
        // 这里暂时都是占位动作，你后续可以接真逻辑
        switch item.title {
        case "拨号":   showToast("准备拨打 \(name)")
        case "短信":   showToast("准备给 \(name) 发短信")
        case "收藏":   showToast("已收藏 \(name)")
        case "编辑":   showToast("进入编辑 \(name)")
        case "删除":   showToast("删除 \(name)（占位）")
        case "分享":   showToast("分享 \(name)（占位）")
        case "黑名单": showToast("已将 \(name) 加入黑名单（占位）")
        case "复制":   showToast("已复制 \(name)")
        case "更多":   showToast("更多操作（占位）")
        default:       break
        }
    }

    private func showToast(_ text: String) {
        toast = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            withAnimation { toast = nil }
        }
    }

    private struct GridItemModel: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
    }
}

// MARK: - 通讯录一级：九宫格列表
private struct ContactsGridView: View {
    let contacts: [String]
    var onSelect: (Int) -> Void

    private let cols = [
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
        GridItem(.flexible(), spacing: 6),
    ]

    var body: some View {
        VStack(spacing: 8) {
            Text("通讯录")
                .pixelFont(size: 16)
                .foregroundStyle(.black)

            LazyVGrid(columns: cols, spacing: 6) {
                ForEach(contacts.indices, id: \.self) { idx in
                    Button {
                        onSelect(idx)
                    } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.black.opacity(0.15))
                                .overlay(RoundedRectangle(cornerRadius: 2).stroke(.black, lineWidth: 1))
                                .frame(height: 54)

                            VStack(spacing: 3) {
                                Image(systemName: "person.crop.circle")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(height: 18)
                                    .foregroundStyle(.black)
                                HStack(spacing: 4) {
                                    // 左侧显示 1~9 的数字（老机键位感）
                                    if idx < 9 {
                                        Text("\(idx + 1)")
                                            .pixelFont(size: 10)
                                            .foregroundStyle(.black.opacity(0.9))
                                    }
                                    Text(contacts[idx])
                                        .pixelFont(size: 12)
                                        .foregroundStyle(.black)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
        }
        .padding(.top, 6)
    }
}

