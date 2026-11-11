import Foundation
import SwiftData

/// 날짜당 1행: 휴식 여부 + 하루 회고
@Model
final class DayEntry {
    @Attribute(.unique) var date: Date = Date()
    var isRest: Bool = false
    var reflection: String = ""
    /// 회고를 쓸 때 보여준 질문
    var reflectionQuestion: String = ""

    init(date: Date) {
        self.date = date
    }

    static func fetchOrCreate(_ day: Date, in context: ModelContext) -> DayEntry {
        let descriptor = FetchDescriptor<DayEntry>(predicate: #Predicate { $0.date == day })
        if let found = try? context.fetch(descriptor).first { return found }
        let entry = DayEntry(date: day)
        context.insert(entry)
        return entry
    }
}
