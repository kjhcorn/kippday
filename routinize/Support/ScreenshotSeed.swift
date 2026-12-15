#if DEBUG
import SwiftUI
import SwiftData

/// App Store 스크린샷용: `-shotSeed YES` 로 실행하면 예시 데이터를 넣고, `-shotTab stats` 로 탭을 고른다. 디버그 빌드 전용.
enum ScreenshotSeed {
    static func run(_ context: ModelContext, setTab: @escaping (AppTab) -> Void) {
        let d = UserDefaults.standard
        // 화면 복원(SceneStorage)이 끝난 뒤에 탭을 바꾼다
        if let t = d.string(forKey: "shotTab"), let v = AppTab(rawValue: t) { DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { setTab(v) } }
        guard d.bool(forKey: "shotSeed"), (try? context.fetchCount(FetchDescriptor<Routine>())) == 0 else { return }

        let items: [(String, String, TimeSlot)] = [("💧", "물 2L 마시기", .morning), ("🏃", "30분 걷기", .noon), ("📖", "책 20쪽 읽기", .evening),
                                                  ("🧘", "스트레칭", .morning), ("✍️", "일기 쓰기", .evening), ("🥗", "채소 먹기", .noon)]
        let routines = items.enumerated().map { Routine(name: $1.1, emoji: $1.0, weekdays: Array(1...7), timeSlot: $1.2, sortOrder: $0) }
        routines.forEach(context.insert)

        let today = Date().dayStart
        for back in 0..<120 {
            let day = Calendar.current.date(byAdding: .day, value: -back, to: today)!
            if back > 0, back % 13 == 0 { DayEntry.fetchOrCreate(day, in: context).isRest = true; continue }
            for (i, r) in routines.enumerated() {
                let skip = back == 0 ? i == 3 : (back * 7 + i * 5) % 9 < 2
                if !skip { context.insert(Completion(date: day, routine: r)) }
            }
        }
        Badge.allCases.forEach { context.insert(EarnedBadge(id: $0.rawValue)) }
        let e = DayEntry.fetchOrCreate(today, in: context)
        e.reflection = "오늘도 천천히, 내 속도로 했어요."
        try? context.save()
    }
}
#endif
