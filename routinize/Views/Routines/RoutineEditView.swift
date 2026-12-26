import SwiftUI
import SwiftData

struct RoutineEditView: View {
    @Environment(\.appTheme) private var theme
    let routine: Routine?
    let nextOrder: Int

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var emoji: String
    @State private var weekdays: Set<Int>
    @State private var slot: TimeSlot
    @State private var reminderOn: Bool
    @State private var reminderTime: Date
    @State private var nagOn: Bool
    @State private var nagTime: Date
    @State private var showPro = false
    @State private var denied = false
    @AppStorage(Pro.key) private var pro = false
    @State private var modeIDs: Set<UUID>
    @State private var levelTexts: [String]
    @State private var kind: RoutineKind
    @State private var unit: String
    @State private var minText: String
    @State private var maxText: String
    @Query(sort: \RoutineMode.sortOrder) private var modes: [RoutineMode]

    init(routine: Routine?, nextOrder: Int) {
        self.routine = routine
        self.nextOrder = nextOrder
        _name = State(initialValue: routine?.name ?? "")
        _emoji = State(initialValue: routine?.emoji ?? "✨")
        _weekdays = State(initialValue: Set(routine?.weekdays ?? Array(1...7)))
        _slot = State(initialValue: routine?.timeSlot ?? .anytime)
        _kind = State(initialValue: routine?.kind ?? .check)
        _unit = State(initialValue: routine?.unit ?? "")
        _minText = State(initialValue: routine?.valueMin?.formatted() ?? "")
        _maxText = State(initialValue: routine?.valueMax?.formatted() ?? "")
        _levelTexts = State(initialValue: Level.allCases.map { routine?.text(for: $0) ?? "" })
        _modeIDs = State(initialValue: Set(routine?.modeIDs ?? []))
        _reminderOn = State(initialValue: routine?.reminderMinutes != nil)
        _reminderTime = State(initialValue: Date(minutes: routine?.reminderMinutes ?? 9 * 60))
        _nagOn = State(initialValue: routine?.nagMinutes != nil)
        _nagTime = State(initialValue: Date(minutes: routine?.nagMinutes ?? 20 * 60))
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !weekdays.isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        EmojiField(emoji: $emoji)
                        TextField("루틴 이름", text: $name)
                    }
                }

                Section {
                    if pro || Sales.proEnabled {
                        Picker("유형", selection: $kind) {
                            Text("체크").tag(RoutineKind.check)
                            Text("숫자 기록").tag(RoutineKind.number)
                        }
                        .pickerStyle(.segmented)
                        .disabled(!pro && kind == .check)
                    }
                    if kind == .number {
                        TextField("단위 (예: kg, 시간, 점)", text: $unit)
                        HStack {
                            TextField("최솟값", text: $minText).keyboardType(.decimalPad)
                            Text("~").foregroundStyle(.secondary)
                            TextField("최댓값", text: $maxText).keyboardType(.decimalPad)
                        }
                    }
                } footer: {
                    Text(kind == .number ? "숫자를 기록하면 그날 완료로 쳐요. 범위는 비워 둘 수 있어요 (컨디션이면 1~5). 건강 기록은 참고용이며 의학적 조언이 아니에요." : (pro || !Sales.proEnabled) ? "탭 한 번으로 완료해요." : "탭 한 번으로 완료해요. 숫자 기록과 난이도는 프로 기능이에요.")
                }

                Section("반복 요일") {
                    HStack(spacing: 6) {
                        ForEach(1...7, id: \.self) { d in
                            let on = weekdays.contains(d)
                            Button(Weekday.name(d)) {
                                if on { weekdays.remove(d) } else { weekdays.insert(d) }
                            }
                            .buttonStyle(.plain)
                            .frame(maxWidth: .infinity, minHeight: 36)
                            .background(on ? theme.accentColor : Color.secondary.opacity(0.15), in: Circle())
                            .foregroundStyle(on ? Color.white : .primary)
                        }
                    }
                }

                Section("시간대") {
                    Picker("시간대", selection: $slot) {
                        ForEach(TimeSlot.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                if kind == .check && (pro || Sales.proEnabled) { Section {
                    ForEach(Level.allCases) { level in
                        HStack {
                            Text(level.title).foregroundStyle(level.color).frame(width: 56, alignment: .leading)
                            TextField(["스트레칭 5분", "홈트 20분", "헬스 1시간"][level.rawValue], text: $levelTexts[level.rawValue])
                        }
                    }
                } header: {
                    Text("난이도 (선택)")
                } footer: {
                    Text(pro ? "그날 컨디션에 맞춰 골라서 체크해요. 어떤 단계든 완료예요. 비워 두면 단계 없이 체크만 해요." : "난이도 설정은 프로 기능이에요.")
                }
                .disabled(!pro) }

                if !modes.isEmpty {
                    Section {
                        ForEach(modes) { mode in
                            Toggle("\(mode.emoji) \(mode.name)", isOn: Binding(
                                get: { modeIDs.contains(mode.id) },
                                set: { if $0 { modeIDs.insert(mode.id) } else { modeIDs.remove(mode.id) } }))
                        }
                    } header: {
                        Text("모드")
                    } footer: {
                        Text("아무것도 고르지 않으면 모든 모드에서 보여요.")
                    }
                }

                Section {
                    Toggle("알림 받기", isOn: Notifications.gated($reminderOn, denied: $denied))
                    if reminderOn {
                        DatePicker("시간", selection: $reminderTime, displayedComponents: .hourAndMinute)
                        if pro || Sales.proEnabled {
                            Toggle(pro ? "안 했으면 다시 알림" : "안 했으면 다시 알림 (프로)", isOn: Binding(
                                get: { nagOn && pro },
                                set: { if pro { nagOn = $0 } else { showPro = true } }))
                        }
                        if nagOn && pro {
                            DatePicker("다시 알림 시간", selection: $nagTime, displayedComponents: .hourAndMinute)
                        }
                    }
                } footer: {
                    if pro || Sales.proEnabled { Text("다시 알림은 그날 이미 완료했다면 울리지 않아요.") }
                }
            }
            .notificationDeniedAlert($denied)
            .sheet(isPresented: $showPro) { ProSheet() }
            .warmBackground()
            .navigationTitle(routine == nil ? "새 루틴" : "루틴 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("저장", action: save).disabled(!canSave) }
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let icon = emoji.isEmpty ? "✨" : emoji
        let days = weekdays.sorted()
        if let routine {
            routine.name = trimmed
            routine.emoji = icon
            routine.weekdays = days
            routine.timeSlot = slot
            routine.modeIDs = Array(modeIDs)
            applyDetails(to: routine)
            routine.reminderMinutes = reminderOn ? reminderTime.minutesOfDay : nil
            routine.nagMinutes = reminderOn && nagOn && pro ? nagTime.minutesOfDay : nil
        } else {
            let new = Routine(name: trimmed, emoji: icon, weekdays: days, timeSlot: slot, sortOrder: nextOrder)
            new.modeIDs = Array(modeIDs)
            applyDetails(to: new)
            new.reminderMinutes = reminderOn ? reminderTime.minutesOfDay : nil
            new.nagMinutes = reminderOn && nagOn && pro ? nagTime.minutesOfDay : nil
            context.insert(new)
        }
        dismiss()
    }

    private func applyDetails(to routine: Routine) {
        let t = levelTexts.map { $0.trimmingCharacters(in: .whitespaces) }
        routine.lightText = t[0]; routine.basicText = t[1]; routine.highText = t[2]
        routine.kind = kind
        routine.unit = unit.trimmingCharacters(in: .whitespaces)
        routine.valueMin = Double(minText.replacingOccurrences(of: ",", with: "."))
        routine.valueMax = Double(maxText.replacingOccurrences(of: ",", with: "."))
    }
}
