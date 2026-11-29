import Foundation
import SwiftData

enum TimeSlot: String, Codable, CaseIterable, Identifiable {
    case morning, noon, evening, anytime

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: "아침"
        case .noon: "점심"
        case .evening: "저녁"
        case .anytime: "언제든"
        }
    }

    var symbol: String {
        switch self {
        case .morning: "sunrise.fill"
        case .noon: "sun.max.fill"
        case .evening: "moon.stars.fill"
        case .anytime: "clock.fill"
        }
    }
}

/// check = 탭으로 완료, number = 숫자를 기록하면 완료 (몸무게·수면 시간 등)
enum RoutineKind: String, Codable {
    case check, number
}

@Model
final class Routine {
    var id: UUID = UUID()
    var name: String = ""
    var emoji: String = "✨"
    /// Calendar weekday 값 (1=일 … 7=토)
    var weekdays: [Int] = Array(1...7)
    var timeSlot: TimeSlot = TimeSlot.anytime
    var sortOrder: Int = 0
    /// 알림 시간(자정 기준 분). nil = 알림 없음
    var reminderMinutes: Int?
    /// 프로: 두 번째 알림 시간. 그날 이미 완료했으면 울리지 않는다. nil = 없음
    var nagMinutes: Int?
    /// 소속 모드. 비어 있으면 모든 모드에서 표시
    var modeIDs: [UUID] = []
    /// 난이도별 설명 (예: 스트레칭 5분). 비어 있는 단계는 선택지에서 빠진다.
    var kind: RoutineKind = RoutineKind.check
    var unit: String = ""
    var valueMin: Double?
    var valueMax: Double?
    var lightText: String = ""
    var basicText: String = ""
    var highText: String = ""
    var createdAt: Date = Date()

    func text(for level: Level) -> String {
        switch level {
        case .light: lightText
        case .basic: basicText
        case .high: highText
        }
    }

    func valueText(_ v: Double) -> String {
        v.formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) + (unit.isEmpty ? "" : " \(unit)")
    }

    var definedLevels: [Level] { Level.allCases.filter { !text(for: $0).isEmpty } }

    @Relationship(deleteRule: .cascade, inverse: \Completion.routine)
    var completions: [Completion] = []

    init(name: String, emoji: String, weekdays: [Int], timeSlot: TimeSlot, sortOrder: Int) {
        self.name = name
        self.emoji = emoji
        self.weekdays = weekdays
        self.timeSlot = timeSlot
        self.sortOrder = sortOrder
    }
}
