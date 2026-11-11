import Foundation
import SwiftData

/// JSON 백업 포맷. 필드를 추가할 때는 옵셔널로 추가하고, 깨는 변경이면 version 을 올린다.
struct BackupFile: Codable {
    var version = 1
    var exportedAt = Date()
    var routines: [R]
    var completions: [C]
    var entries: [E]
    var todos: [T]
    var modes: [M]?
    var schedules: [SC]?
    var questions: [Q]?
    var vacations: [V]?
    var badges: [B]?
    var planner: [P]?
    var plannerLabels: [PL]?
    var settings: S

    struct R: Codable {
        var id: UUID; var name: String; var emoji: String; var weekdays: [Int]
        var timeSlot: TimeSlot; var sortOrder: Int; var reminderMinutes: Int?; var createdAt: Date
        var modeIDs: [UUID]?
        var kind: String?; var unit: String?; var valueMin: Double?; var valueMax: Double?
        var lightText: String?; var basicText: String?; var highText: String?
    }
    struct M: Codable { var id: UUID; var name: String; var emoji: String; var sortOrder: Int }
    struct SC: Codable { var date: Date; var modeID: UUID }
    struct P: Codable { var date: Date; var index: Int; var layer: Int; var category: Int }
    struct PL: Codable { var key: Int; var name: String; var emoji: String; var red: Double; var green: Double; var blue: Double; var sortOrder: Int }
    struct B: Codable { var id: String; var date: Date }
    struct V: Codable { var start: Date; var end: Date }
    struct C: Codable { var routineID: UUID; var date: Date; var level: Int?; var value: Double? }
    struct E: Codable { var date: Date; var isRest: Bool; var reflection: String; var question: String? }
    struct Q: Codable { var text: String; var sortOrder: Int }
    struct T: Codable { var title: String; var date: Date; var isDone: Bool; var createdAt: Date }
    struct S: Codable {
        var green: Int; var yellow: Int
        var morningOn: Bool; var morningMinutes: Int; var eveningOn: Bool; var eveningMinutes: Int
        var currentModeID: String?
        var confettiOn: Bool?
    }
}

enum Backup {
    static func make(in context: ModelContext) throws -> BackupFile {
        let d = UserDefaults.standard
        func int(_ k: String, _ fallback: Int) -> Int { d.object(forKey: k) as? Int ?? fallback }
        return BackupFile(
            routines: try context.fetch(FetchDescriptor<Routine>()).map {
                .init(id: $0.id, name: $0.name, emoji: $0.emoji, weekdays: $0.weekdays, timeSlot: $0.timeSlot,
                      sortOrder: $0.sortOrder, reminderMinutes: $0.reminderMinutes, createdAt: $0.createdAt,
                      modeIDs: $0.modeIDs, kind: $0.kind.rawValue, unit: $0.unit, valueMin: $0.valueMin, valueMax: $0.valueMax,
                      lightText: $0.lightText, basicText: $0.basicText, highText: $0.highText)
            },
            completions: try context.fetch(FetchDescriptor<Completion>()).compactMap { c in
                c.routine.map { .init(routineID: $0.id, date: c.date, level: c.level.rawValue, value: c.value) }
            },
            entries: try context.fetch(FetchDescriptor<DayEntry>()).map {
                .init(date: $0.date, isRest: $0.isRest, reflection: $0.reflection, question: $0.reflectionQuestion)
            },
            todos: try context.fetch(FetchDescriptor<Todo>()).map {
                .init(title: $0.title, date: $0.date, isDone: $0.isDone, createdAt: $0.createdAt)
            },
            modes: try context.fetch(FetchDescriptor<RoutineMode>()).map {
                .init(id: $0.id, name: $0.name, emoji: $0.emoji, sortOrder: $0.sortOrder)
            },
            schedules: try context.fetch(FetchDescriptor<ModeSchedule>()).map { .init(date: $0.date, modeID: $0.modeID) },
            questions: try context.fetch(FetchDescriptor<ReflectionQuestion>()).map { .init(text: $0.text, sortOrder: $0.sortOrder) },
            vacations: try context.fetch(FetchDescriptor<Vacation>()).map { .init(start: $0.start, end: $0.end) },
            badges: try context.fetch(FetchDescriptor<EarnedBadge>()).map { .init(id: $0.id, date: $0.earnedAt) },
            planner: try context.fetch(FetchDescriptor<PlannerSlot>()).map { .init(date: $0.date, index: $0.index, layer: $0.layer, category: $0.category) },
            plannerLabels: try context.fetch(FetchDescriptor<PlannerLabel>()).map { .init(key: $0.key, name: $0.name, emoji: $0.emoji, red: $0.red, green: $0.green, blue: $0.blue, sortOrder: $0.sortOrder) },
            settings: .init(green: int(TrafficKey.green, TrafficKey.defaultGreen),
                            yellow: int(TrafficKey.yellow, TrafficKey.defaultYellow),
                            morningOn: d.bool(forKey: NotifKey.morningOn),
                            morningMinutes: int(NotifKey.morningMinutes, NotifKey.defaultMorning),
                            eveningOn: d.bool(forKey: NotifKey.eveningOn),
                            eveningMinutes: int(NotifKey.eveningMinutes, NotifKey.defaultEvening),
                            currentModeID: d.string(forKey: ModeKey.current),
                            confettiOn: d.object(forKey: EffectKey.confetti) as? Bool))
    }

    /// 임시 폴더에 `routinize-backup-날짜.json` 을 쓰고 URL 을 돌려준다 (ShareLink 용).
    static func exportFile(in context: ModelContext) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let name = "routinize-backup-\(Date().formatted(.iso8601.year().month().day())).json"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try encoder.encode(make(in: context)).write(to: url, options: .atomic)
        return url
    }

    /// 기존 데이터를 모두 지우고 백업으로 교체한다. 디코딩에 실패하면 아무것도 건드리지 않는다.
    static func restore(from url: URL, into context: ModelContext) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let file = try decoder.decode(BackupFile.self, from: Data(contentsOf: url))
        guard file.version <= 1 else { throw CocoaError(.fileReadCorruptFile) }

        try context.delete(model: Routine.self)   // Completion 은 cascade
        try context.delete(model: Completion.self)
        try context.delete(model: DayEntry.self)
        try context.delete(model: Todo.self)
        try context.delete(model: RoutineMode.self)
        try context.delete(model: ModeSchedule.self)
        try context.delete(model: Vacation.self)

        var byID: [UUID: Routine] = [:]
        for r in file.routines {
            let routine = Routine(name: r.name, emoji: r.emoji, weekdays: r.weekdays, timeSlot: r.timeSlot, sortOrder: r.sortOrder)
            routine.id = r.id
            routine.reminderMinutes = r.reminderMinutes
            routine.createdAt = r.createdAt
            routine.modeIDs = r.modeIDs ?? []
            routine.kind = RoutineKind(rawValue: r.kind ?? "") ?? .check
            routine.unit = r.unit ?? ""
            routine.valueMin = r.valueMin
            routine.valueMax = r.valueMax
            routine.lightText = r.lightText ?? ""
            routine.basicText = r.basicText ?? ""
            routine.highText = r.highText ?? ""
            context.insert(routine)
            byID[r.id] = routine
        }
        for m in file.modes ?? [] {
            let mode = RoutineMode(name: m.name, emoji: m.emoji, sortOrder: m.sortOrder)
            mode.id = m.id
            context.insert(mode)
        }
        if let questions = file.questions {
            try context.delete(model: ReflectionQuestion.self)
            for q in questions { context.insert(ReflectionQuestion(text: q.text, sortOrder: q.sortOrder)) }
            UserDefaults.standard.set(true, forKey: ReflectionDefaults.seededKey)
        }
        if let badges = file.badges {
            try context.delete(model: EarnedBadge.self)
            for b in badges { context.insert(EarnedBadge(id: b.id, earnedAt: b.date)) }
        }
        if let labels = file.plannerLabels {
            try context.delete(model: PlannerLabel.self)
            for l in labels { context.insert(PlannerLabel(key: l.key, name: l.name, emoji: l.emoji, rgb: (l.red, l.green, l.blue), sortOrder: l.sortOrder)) }
            UserDefaults.standard.set(true, forKey: PlannerLabel.seededKey)
        }
        if let planner = file.planner {
            try context.delete(model: PlannerSlot.self)
            for s in planner { context.insert(PlannerSlot(date: s.date, index: s.index, layer: s.layer, category: s.category)) }
        }
        for sc in file.schedules ?? [] { context.insert(ModeSchedule(date: sc.date, modeID: sc.modeID)) }
        for v in file.vacations ?? [] { context.insert(Vacation(start: v.start, end: v.end)) }
        for c in file.completions { if let r = byID[c.routineID] { context.insert(Completion(date: c.date, routine: r, level: Level(rawValue: c.level ?? 1) ?? .basic, value: c.value)) } }
        for e in file.entries {
            let entry = DayEntry(date: e.date)
            entry.isRest = e.isRest
            entry.reflection = e.reflection
            entry.reflectionQuestion = e.question ?? ""
            context.insert(entry)
        }
        for t in file.todos {
            let todo = Todo(title: t.title, date: t.date)
            todo.isDone = t.isDone
            todo.createdAt = t.createdAt
            context.insert(todo)
        }
        try context.save()

        let d = UserDefaults.standard, s = file.settings
        d.set(s.green, forKey: TrafficKey.green); d.set(s.yellow, forKey: TrafficKey.yellow)
        d.set(s.morningOn, forKey: NotifKey.morningOn); d.set(s.morningMinutes, forKey: NotifKey.morningMinutes)
        d.set(s.eveningOn, forKey: NotifKey.eveningOn); d.set(s.eveningMinutes, forKey: NotifKey.eveningMinutes)
        d.set(s.currentModeID ?? "", forKey: ModeKey.current)
        if let c = s.confettiOn { d.set(c, forKey: EffectKey.confetti) }
    }
}
