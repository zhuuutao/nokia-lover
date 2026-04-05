import SwiftUI

struct ScreenArea<Content: View>: View {
    let state: PhonePowerState
    @ViewBuilder var content: Content
    
    var body: some View {
        ZStack(alignment: .top) {
            if case .off = state {
                EmptyView()
            } else {
                // 状态栏
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                        Image(systemName: "signal")
                        Image(systemName: "envelope")
                    }
                    Spacer()
                    Image(systemName: "battery.100")
                }
                .font(.caption)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .foregroundStyle(.black)
                
                VStack {
                    Spacer()
                    content
                        .padding(.horizontal, 20)
                    Spacer().frame(height: 36) // 软键区
                }
            }
        }
        .overlay {
            if case .off = state {
                RoundedRectangle(cornerRadius: 22).fill(Color.black)
            }
        }
    }
}
