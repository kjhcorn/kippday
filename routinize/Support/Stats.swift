import Foundation

struct DayStat: Identifiable {
    let date: Date
    let done: Int
    let total: Int
    let isRest: Bool
    var id: Date { date }
    /// 휴식일이거나 해당 루틴이 없는 날은 nil → 평균·그래프에서 제외
    var rate: Double? { isRest || total == 0 ? nil : Double(done) / Double(total) }
}

struct ValuePoint: Identifiable {
    let date: Date
    let value: Double
    var id: Date { date }
}

struct ValueSeries: Identifiable {
    let routine: Routine
    let points: [ValuePoint]
    var id: UUID { routine.id }
}

struct RoutineStat: Identifiable {
    let routine: Routine
    let done: Int
    let total: Int
    var id: UUID { routine.id }
    var percent: Int { done * 100 / total }
}

/// 현재 루틴 목록 기준으로 날짜별 달성률을 계산한다 (루틴 생성일 이전 날짜는 해당 루틴을 세지 않음).
struct StatsData {
    let routines: [Routine]
    private let doneByDay: [Date: Set<UUID>]
    private let levelsByDay: [Date: [UUID: Level]]
    private let valuesByDay: [Date: [UUID: Double]]
    private let restDays: Set<Date>
    private let plan: ModePlan
    private let today = Date().dayStart

    init(routines: [Routine], completions: [Completion], entries: [DayEntry], plan: ModePlan) {
        self.routines = routines
        self.plan = plan
        var done: [Date: Set<UUID>] = [:]
        var levels: [Date: [UUID: Level]] = [:]
        var values: [Date: [UUID: Double]] = [:]
        for c in completions {
            guard let id = c.routine?.id else { continue }
            done[c.date, default: []].insert(id)
            levels[c.date, default: [:]][id] = c.level
            if let v = c.value { values[c.date, default: [:]][id] = v }
        }
        doneByDay = done
        levelsByDay = levels
        valuesByDay = values
        restDays = Set(entries.filter(\.isRest).map(\.date))
    }

    /// 요일·모드 규칙에 해당하거나, 규칙과 무관하게 그날 완료한 루틴
    private func scheduled(_ routine: Routine, on day: Date) -> Bool {
        let byRule = day <= today && day >= routine.createdAt.dayStart && plan.includes(routine, on: day)
        return byRule || doneByDay[day]?.contains(routine.id) == true
    }

    func stat(on day: Date) -> DayStat {
        let items = routines.filter { scheduled($0, on: day) }
        let done = items.filter { doneByDay[day]?.contains($0.id) == true }.count
        return DayStat(date: day, done: done, total: items.count, isRest: restDays.contains(day) || plan.isVacation(day))
    }

    /// `end` 포함, 거꾸로 `count`일
    func days(endingAt end: Date, count: Int) -> [DayStat] {
        (0..<count).reversed().compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: end) }.map(stat(on:))
    }

    func routineStats(over days: [DayStat]) -> [RoutineStat] {
        routines.compactMap { r in
            let counted = days.filter { !$0.isRest && scheduled(r, on: $0.date) }
            guard !counted.isEmpty else { return nil }
            return RoutineStat(routine: r, done: counted.filter { doneByDay[$0.date]?.contains(r.id) == true }.count,
                               total: counted.count)
        }
    }

    /// 단계가 2개 이상 정의된 루틴의 완료만, 휴식·휴가일 제외하고 단계별로 센다.
    func levelCounts(over days: [DayStat]) -> [(level: Level, count: Int)] {
        let leveled = Set(routines.filter { $0.definedLevels.count >= 2 }.map(\.id))
        var counts: [Level: Int] = [:]
        for day in days where !day.isRest {
            for (id, level) in levelsByDay[day.date] ?? [:] where leveled.contains(id) { counts[level, default: 0] += 1 }
        }
        return Level.allCases.map { ($0, counts[$0] ?? 0) }
    }

    /// 숫자 기록 루틴별 값 추이 (휴식·휴가일 제외)
    func valueSeries(over days: [DayStat]) -> [ValueSeries] {
        routines.filter { $0.kind == .number }.compactMap { r in
            let points = days.filter { !$0.isRest }.compactMap { d in
                valuesByDay[d.date]?[r.id].map { ValuePoint(date: d.date, value: $0) }
            }
            return points.isEmpty ? nil : ValueSeries(routine: r, points: points)
        }
    }
}
