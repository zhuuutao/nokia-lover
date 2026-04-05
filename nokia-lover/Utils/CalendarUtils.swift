import Foundation

func firstOfMonth(_ date: Date) -> Date {
    let cal = Calendar.current
    let comps = cal.dateComponents([.year, .month], from: date)
    return cal.date(from: comps) ?? date
}

func monthTitle(_ date: Date) -> String {
    let f = DateFormatter()
    f.dateFormat = "yyyy年 M月"
    return f.string(from: date)
}

func monthGrid(baseDate: Date) -> [Date] {
    let cal = Calendar.current
    let first = firstOfMonth(baseDate)
    let weekday = cal.component(.weekday, from: first) // 周日=1
    let start = cal.date(byAdding: .day, value: -(weekday - 1), to: first)!
    return (0..<42).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
}
