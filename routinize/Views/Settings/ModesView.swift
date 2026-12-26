import SwiftUI
import SwiftData

struct ModesView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RoutineMode.sortOrder) private var modes: [RoutineMode]
    @Query private var routines: [Routine]
    @Query(sort: \ModeSchedule.date) private var schedules: [ModeSchedule]
    @Query(sort: \Vacation.start) private var vacations: [Vacation]
    @AppStorage(ModeKey.current) private var currentMode = ""
    @State private var editing: RoutineMode?
    @State private var addingMode = false
    @State private var showPro = false
    @State private var showLimit = false
    @AppStorage(Pro.key) private var pro = false
    @State private var addingSchedule = false
    @State private var addingVacation = false

    private var upcoming: [ModeSchedule] { schedules.filter { $0.date >= Date().dayStart } }

    var body: some View {
        List {
            Section {
                ForEach(modes) { mode in
                    Button("\(mode.emoji) \(mode.name)") { editing = mode }.foregroundStyle(.primary)
                }
                .onDelete(perform: deleteModes)
                Button("모드 추가", systemImage: "plus") {
                    if pro || modes.count < Pro.freeModeLimit { addingMode = true }
                    else if Sales.proEnabled { showPro = true } else { showLimit = true }
                }
            } header: {
                Text("모드")
            } footer: {
                Text("루틴 편집에서 어떤 모드에 넣을지 고르세요. 오늘 탭에서 바로 전환할 수 있어요.")
            }

            if !modes.isEmpty && (pro || Sales.proEnabled) {
                Section("모드 예약") {
                    ForEach(upcoming) { s in
                        LabeledContent(s.date.formatted(.dateTime.month().day().weekday().locale(Locale(identifier: "ko_KR"))),
                                       value: modes.first { $0.id == s.modeID }.map { "\($0.emoji) \($0.name)" } ?? "")
                    }
                    .onDelete { offsets in offsets.map { upcoming[$0] }.forEach(context.delete) }
                    Button("모드 예약", systemImage: "calendar.badge.plus") { if pro { addingSchedule = true } else { showPro = true } }
                }
            }

            Section {
                ForEach(vacations) { v in
                    Text("🏖️ \(v.start.formatted(.dateTime.month().day())) ~ \(v.end.formatted(.dateTime.month().day()))")
                }
                .onDelete { offsets in offsets.map { vacations[$0] }.forEach(context.delete) }
                Button("휴가 추가", systemImage: "plus") { addingVacation = true }
            } header: {
                Text("휴가 기간")
            } footer: {
                Text("휴가 중에는 알림이 오지 않고 통계에서도 빠져요.")
            }
        }
        .warmBackground()
        .navigationTitle("루틴 모드 · 휴가")
        .sheet(isPresented: $showPro) { ProSheet() }
        .alert("루틴 모드는 \(Pro.freeModeLimit)개까지 만들 수 있어요", isPresented: $showLimit) {
            Button("확인", role: .cancel) {}
        } message: { Text("안 쓰는 모드를 지우면 새로 만들 수 있어요.") }
        .sheet(isPresented: $addingMode) { ModeEditSheet(mode: nil, nextOrder: (modes.map(\.sortOrder).max() ?? -1) + 1) }
        .sheet(item: $editing) { ModeEditSheet(mode: $0, nextOrder: 0) }
        .sheet(isPresented: $addingSchedule) {
            RangeSheet(title: "모드 예약", modes: modes) { start, end, mode in
                guard let mode else { return }
                forEachDay(start, end) { ModeSchedule.set($0, to: mode, in: context) }
            }
        }
        .sheet(isPresented: $addingVacation) {
            RangeSheet(title: "휴가 추가", modes: nil) { start, end, _ in
                context.insert(Vacation(start: start.dayStart, end: end.dayStart))
            }
        }
    }

    private func deleteModes(_ offsets: IndexSet) {
        for mode in offsets.map({ modes[$0] }) {
            routines.forEach { $0.modeIDs.removeAll { id in id == mode.id } }
            schedules.filter { $0.modeID == mode.id }.forEach(context.delete)
            if currentMode == mode.id.uuidString { currentMode = "" }
            context.delete(mode)
        }
    }
}

/// start~end(포함) 각 날짜에 대해 실행. 최대 1년.
private func forEachDay(_ start: Date, _ end: Date, _ body: (Date) -> Void) {
    var day = start.dayStart
    for _ in 0..<366 where day <= end.dayStart {
        body(day)
        day = Calendar.current.date(byAdding: .day, value: 1, to: day) ?? end.dayStart.addingTimeInterval(1)
    }
}

private struct ModeEditSheet: View {
    let mode: RoutineMode?
    let nextOrder: Int
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var emoji: String

    init(mode: RoutineMode?, nextOrder: Int) {
        self.mode = mode
        self.nextOrder = nextOrder
        _name = State(initialValue: mode?.name ?? "")
        _emoji = State(initialValue: mode?.emoji ?? "📋")
    }

    var body: some View {
        NavigationStack {
            Form {
                HStack {
                    EmojiField(emoji: $emoji)
                    TextField("모드 이름 (예: 여행)", text: $name)
                }
            }
            .warmBackground()
            .navigationTitle(mode == nil ? "새 모드" : "모드 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.height(220)])
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let icon = emoji.isEmpty ? "📋" : emoji
        if let mode { mode.name = trimmed; mode.emoji = icon }
        else { context.insert(RoutineMode(name: trimmed, emoji: icon, sortOrder: nextOrder)) }
        dismiss()
    }
}

/// 기간(시작~종료) 선택 시트. `modes` 가 있으면 모드도 고른다.
private struct RangeSheet: View {
    let title: String
    let modes: [RoutineMode]?
    let onSave: (Date, Date, UUID?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var start = Date()
    @State private var end = Date()
    @State private var modeID: UUID?

    init(title: String, modes: [RoutineMode]?, onSave: @escaping (Date, Date, UUID?) -> Void) {
        self.title = title
        self.modes = modes
        self.onSave = onSave
        _modeID = State(initialValue: modes?.first?.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("시작", selection: $start, displayedComponents: .date)
                DatePicker("종료", selection: $end, in: start..., displayedComponents: .date)
                if let modes {
                    Picker("모드", selection: $modeID) {
                        ForEach(modes) { Text("\($0.emoji) \($0.name)").tag(Optional($0.id)) }
                    }
                }
            }
            .onChange(of: start) { _, new in if end < new { end = new } }
            .warmBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장") { onSave(start, end, modeID); dismiss() }
                        .disabled(modes != nil && modeID == nil)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
