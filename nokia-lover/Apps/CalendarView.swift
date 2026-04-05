import SwiftUI

struct CalendarPage: View {
    let monthOffset: Int
    let selected: Date
    var body: some View {
        VStack(spacing: 8) {
            let base = Calendar.current.date(byAdding: .month, value: monthOffset, to: firstOfMonth(Date()))!
            let days = monthGrid(baseDate: base)
            Text(monthTitle(base))
                .font(.system(size: 20, weight: .black))
                .foregroundStyle(.black)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(["日","一","二","三","四","五","六"], id: \.self) { w in
                    Text(w).font(.system(size: 12, weight: .bold)).foregroundStyle(.black.opacity(0.8))
                }
                ForEach(days, id: \.self) { d in
                    let isSel = Calendar.current.isDate(d, inSameDayAs: selected)
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(.black, lineWidth: 1.5)
                        .background(isSel ? Color.black.opacity(0.12) : .clear)
                        .frame(height: 28)
                        .overlay(
                            Text("\(Calendar.current.component(.day, from: d))")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.black)
                        )
                }
            }
            Text("")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.black.opacity(0.8))
                .padding(.top, 4)
        }
    }
}
