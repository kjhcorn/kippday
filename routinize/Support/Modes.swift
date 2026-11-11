import Foundation

enum ModeKey {
    /// 현재(기본) 모드 id. 빈 문자열 = 모드 없음(전체 루틴)
    static let current = "currentModeID"
}

/// 날짜별로 "어떤 모드가 적용되는지 / 휴가인지 / 루틴이 해당되는지" 를 한 곳에서 판단한다.
/// 홈·통계·알림이 모두 이걸 거치므로 규칙이 어긋나지 않는다.
struct ModePlan {
    let currentID: UUID?
    private let scheduled: [Date: UUID]
    private let vacations: [(start: Date, end: Date)]

    init(currentModeID: String, schedules: [ModeSchedule], vacations: [Vacation]) {
        currentID = UUID(uuidString: currentModeID)
        scheduled = Dictionary(schedules.map { ($0.date, $0.modeID) }, uniquingKeysWith: { a, _ in a })
        self.vacations = vacations.map { ($0.start, $0.end) }
    }

    /// 예약이 있으면 예약, 없으면 현재 모드
    // ponytail: 과거 날짜도 "지금의 현재 모드"로 해석함. 통계는 완료 기록이 있는 루틴을 항상 포함해 보정. 모드 이력이 필요하면 날짜별 기록 저장.
    func modeID(on day: Date) -> UUID? { scheduled[day] ?? currentID }
    func isScheduled(_ day: Date) -> Bool { scheduled[day] != nil }
    func isVacation(_ day: Date) -> Bool { vacations.contains { $0.start <= day && day <= $0.end } }

    /// modeIDs 가 비어 있는 루틴은 모든 모드에서 보인다.
    func includes(_ routine: Routine, on day: Date) -> Bool {
        guard routine.weekdays.contains(day.weekday) else { return false }
        guard !routine.modeIDs.isEmpty, let mode = modeID(on: day) else { return true }
        return routine.modeIDs.contains(mode)
    }
}
