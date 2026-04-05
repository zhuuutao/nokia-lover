import SwiftUI

struct NotesIntroView: View {
    var body: some View {
        VStack(spacing: 10) {
            Text("备忘录").font(.system(size: 22, weight: .black)).foregroundStyle(.black)
            Text("  Z̟̳̙̲̝̜̬̤͙̟͊̿̀̊͒̇a̭̱̰͖̰̲̘̳̞͂̈́̓̊̀̈l̜͓͙̫̪̰̬̓͒̄̊̀̅̓ͅg̖̣͂́̾͊̐̓͋͂̚ͅͅo͔̭̪̜͓̰͓͈̠̗̣̘͛͌̊̀̇͑̓̉́͂̋̚.̰͎͕̞̖̥̭̠̫̖̜̳̊͂̿̇.̗͖̭̰̰̮̠͛̌̿̋͗̀̌̍̃̈̚.̞͎͇͕͊̾͛̒̇͑͂ ")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black)
        }
    }
}

struct MessagesIntroView: View {
    var body: some View {
        VStack(spacing: 10) {
            Text("短信").font(.system(size: 22, weight: .black)).foregroundStyle(.black)
            Text("  Z̟̳̙̲̝̜̬̤͙̟͊̿̀̊͒̇a̭̱̰͖̰̲̘̳̞͂̈́̓̊̀̈l̜͓͙̫̪̰̬̓͒̄̊̀̅̓ͅg̖̣͂́̾͊̐̓͋͂̚ͅͅo͔̭̪̜͓̰͓͈̠̗̣̘͛͌̊̀̇͑̓̉́͂̋̚.̰͎͕̞̖̥̭̠̫̖̜̳̊͂̿̇.̗͖̭̰̰̮̠͛̌̿̋͗̀̌̍̃̈̚.̞͎͇͕͊̾͛̒̇͑͂ ")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.black)
        }
    }
}

struct PlaceholderView: View {
    let text: String
    var body: some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 10)
                .fill(.black.opacity(0.08))
                .frame(height: 180)
                .overlay(
                    Text(text)
                        .font(.system(size: 14, weight: .bold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.black)
                )
            
        }
    }
}
