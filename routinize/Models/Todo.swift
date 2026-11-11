import Foundation
import SwiftData

/// 루틴과 별개인 일회성 할 일. `date` 날의 오늘 화면에 표시된다.
@Model
final class Todo {
    var title: String = ""
    /// startOfDay 로 정규화된 날짜
    var date: Date = Date()
    var isDone: Bool = false
    var createdAt: Date = Date()

    init(title: String, date: Date) {
        self.title = title
        self.date = date
    }
}
