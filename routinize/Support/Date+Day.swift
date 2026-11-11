import Foundation

extension Date {
    var dayStart: Date { Calendar.current.startOfDay(for: self) }
    var weekday: Int { Calendar.current.component(.weekday, from: self) }
}

enum Weekday {
    /// 인덱스 = Calendar weekday - 1
    static let names = ["일", "월", "화", "수", "목", "금", "토"]

    static func name(_ weekday: Int) -> String { names[weekday - 1] }

    static func summary(_ days: [Int]) -> String {
        let set = Set(days)
        if set.count == 7 { return "매일" }
        if set == [2, 3, 4, 5, 6] { return "평일" }
        if set == [1, 7] { return "주말" }
        return (1...7).filter(set.contains).map { name($0) }.joined(separator: " ")
    }
}
