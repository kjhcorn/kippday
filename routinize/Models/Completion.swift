import Foundation
import SwiftData

/// 레코드가 있으면 그날 완료. 체크를 취소하면 삭제한다.
@Model
final class Completion {
    /// startOfDay 로 정규화된 날짜
    var date: Date = Date()
    var routine: Routine?
    /// 어느 단계로 했는지 (단계가 없는 루틴은 .basic)
    var level: Level = Level.basic
    /// 숫자 기록 루틴의 값
    var value: Double?

    init(date: Date, routine: Routine, level: Level = .basic, value: Double? = nil) {
        self.date = date
        self.routine = routine
        self.level = level
        self.value = value
    }
}
