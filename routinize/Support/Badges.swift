import Foundation
import SwiftData

enum Badge: String, CaseIterable, Identifiable {
    case firstCheck, perfectDay, firstReflection, green7, record30, comeback

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .firstCheck: "🌱"
        case .perfectDay: "🌟"
        case .firstReflection: "📝"
        case .green7: "🟢"
        case .record30: "🔥"
        case .comeback: "🌈"
        }
    }

    var title: String {
        switch self {
        case .firstCheck: "첫 걸음"
        case .perfectDay: "완벽한 하루"
        case .firstReflection: "첫 회고"
        case .green7: "7일 연속 초록"
        case .record30: "30일 연속 기록"
        case .comeback: "다시 돌아왔어요"
        }
    }

    var detail: String {
        switch self {
        case .firstCheck: "처음으로 루틴을 완료했어요."
        case .perfectDay: "하루 루틴을 100% 달성했어요."
        case .firstReflection: "처음으로 하루 회고를 남겼어요."
        case .green7: "초록불인 날이 7일 이어졌어요."
        case .record30: "30일 동안 매일 하나 이상 기록했어요."
        case .comeback: "휴식이나 휴가 뒤에 다시 루틴을 시작했어요."
        }
    }
}

struct BadgeProgress {
    var earned: Set<Badge> = []
    var currentGreen = 0, bestGreen = 0
    var currentRecord = 0, bestRecord = 0
}

enum BadgeEngine {
    /// 첫 기록일부터 오늘까지 하루씩 훑는다.
    /// 휴식·휴가일, 해당 루틴이 없는 날, 아직 끝나지 않은 오늘은 연속 기록을 끊지도 늘리지도 않는다.
    static func progress(routines: [Routine], completions: [Completion], entries: [DayEntry],
                         plan: ModePlan, green: Int) -> BadgeProgress {
        var p = BadgeProgress()
        if entries.contains(where: { !$0.reflection.isEmpty }) { p.earned.insert(.firstReflection) }
        guard var day = completions.map(\.date).min() else { return p }
        p.earned.insert(.firstCheck)

        let data = StatsData(routines: routines, completions: completions, entries: entries, plan: plan)
        let today = Date().dayStart
        var afterRest = false
        for _ in 0..<4000 where day <= today {
            defer { day = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? today.addingTimeInterval(86400) }
            let s = data.stat(on: day)
            if s.isRest { afterRest = true; continue }
            if s.total == 0 && s.done == 0 { continue }

            if s.done > 0 {
                if afterRest { p.earned.insert(.comeback); afterRest = false }
                p.currentRecord += 1
                p.bestRecord = max(p.bestRecord, p.currentRecord)
            } else if day != today {
                p.currentRecord = 0
            }

            if s.total > 0, s.done * 100 / s.total >= green {
                p.currentGreen += 1
                p.bestGreen = max(p.bestGreen, p.currentGreen)
            } else if day != today {
                p.currentGreen = 0
            }
            if s.total > 0, s.done == s.total { p.earned.insert(.perfectDay) }
        }
        if p.bestGreen >= 7 { p.earned.insert(.green7) }
        if p.bestRecord >= 30 { p.earned.insert(.record30) }
        return p
    }
}
