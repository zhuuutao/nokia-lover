import SwiftUI

struct SettingsPage: View {
    @Binding var ringOn: Bool
    @Binding var vibrateOn: Bool
    @Binding var powerSave: Bool
    
    var body: some View {
        VStack(spacing: 8) {
            Text("设置").pixelFont(size: 20).foregroundStyle(.black)
            SettingRow(title: "铃声", isOn: $ringOn)
            SettingRow(title: "震动", isOn: $vibrateOn)
            SettingRow(title: "省电模式", isOn: $powerSave)
            Text(" ")
                .pixelFont(size: 12)
                .foregroundStyle(.black.opacity(0.8))
        }
    }
}

struct SettingRow: View {
    let title: String
    @Binding var isOn: Bool
    var body: some View {
        HStack {
            Text(title).pixelFont(size: 16).foregroundStyle(.black)
            Spacer()
            Toggle("", isOn: $isOn).labelsHidden()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8).stroke(.black, lineWidth: 2))
    }
}
