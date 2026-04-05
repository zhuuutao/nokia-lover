import SwiftUI

struct ContactsListView: View {
    let contacts: [String]
    let selectedIndex: Int
    var body: some View {
        VStack(spacing: 8) {
            Text(" ").font(.system(size: 22, weight: .black)).foregroundStyle(.black)
            Text(" ")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.black.opacity(0.9))
            VStack(spacing: 4) {
                ForEach(contacts.indices, id: \.self) { i in
                    HStack {
                        Text("\(i+1). \(contacts[i])")
                        Spacer()
                        if i == selectedIndex { Text("▶︎") }
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .background(i == selectedIndex ? Color.black.opacity(0.1) : .clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
            .padding(.top, 6)
            Text(" ")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.black.opacity(0.8))
                .padding(.top, 4)
        }
    }
}

struct ContactDetailView: View {
    let name: String
    var body: some View {
        VStack(spacing: 10) {
            Text(name)
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(.black)
            PlaceholderView(text: "联系人详情占位（头像/号码/拨号按钮等）")
        }
    }
}
