import Foundation
import SwiftData

/// 루틴 세트 (평일/주말/여행/시험기간 …). 루틴은 `Routine.modeIDs` 로 소속 모드를 가진다.
@Model
final class RoutineMode {
    var id: UUID = UUID()
    var name: String = ""
    var emoji: String = "📋"
    var sortOrder: Int = 0

    init(name: String, emoji: String, sortOrder: Int) {
        self.name = name
        self.emoji = emoji
        self.sortOrder = sortOrder
    }
}

/// 특정 날짜에 쓸 모드 예약 (날짜당 1개)
@Model
final class ModeSchedule {
    @Attribute(.unique) var date: Date = Date()
    var modeID: UUID = UUID()

    init(date: Date, modeID: UUID) {
        self.date = date
        self.modeID = modeID
    }

    static func set(_ day: Date, to modeID: UUID, in context: ModelContext) {
        let descriptor = FetchDescriptor<ModeSchedule>(predicate: #Predicate { $0.date == day })
        if let found = try? context.fetch(descriptor).first {
            found.modeID = modeID
        } else {
            context.insert(ModeSchedule(date: day, modeID: modeID))
        }
    }
}

/// 휴가 기간 (start~end 포함). 알림 없음, 통계 제외.
@Model
final class Vacation {
    var start: Date = Date()
    var end: Date = Date()

    init(start: Date, end: Date) {
        self.start = start
        self.end = end
    }
}
