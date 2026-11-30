import SwiftUI
import SwiftData

/// 날짜가 바뀌면(자정 이후 앱 복귀) 쿼리를 새 날짜로 다시 만든다.
struct TodayView: View {
    @State private var day = Date().dayStart
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            TodayContent(day: day)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { day = Date().dayStart }
        }
    }
}

private struct TodayContent: View {
    @Environment(\.appTheme) private var theme
    let day: Date

    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]
    @Query private var completions: [Completion]
    @Query private var entries: [DayEntry]
    @Query private var todos: [Todo]
    @Query private var overdue: [Todo]
    @Query(sort: \RoutineMode.sortOrder) private var modes: [RoutineMode]
    @Query private var schedules: [ModeSchedule]
    @Query private var vacations: [Vacation]
    @AppStorage(ModeKey.current) private var currentMode = ""
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen
    @AppStorage(TrafficKey.yellow) private var yellow = TrafficKey.defaultYellow
    @State private var showReflection = false
    @State private var askCarryOver = false
    @State private var levelPick: Routine?
    @State private var numberEntry: Routine?
    @State private var showConfetti = false
    @State private var deleting: Routine?
    @AppStorage("collapsedSlots") private var collapsedSlots = ""
    @AppStorage(EffectKey.confetti) private var confettiOn = true

    init(day: Date) {
        self.day = day
        _completions = Query(filter: #Predicate { $0.date == day })
        _entries = Query(filter: #Predicate { $0.date == day })
        _todos = Query(filter: #Predicate<Todo> { $0.date == day }, sort: \Todo.createdAt)
        _overdue = Query(filter: #Predicate<Todo> { $0.date < day && !$0.isDone })
    }

    private var plan: ModePlan { ModePlan(currentModeID: currentMode, schedules: schedules, vacations: vacations) }
    private var todays: [Routine] { let plan = plan; return routines.filter { plan.includes($0, on: day) } }

    /// 홈에서 모드를 바꾸면 현재 모드가 바뀌고, 오늘 예약이 있으면 그 예약도 같이 바뀐다.
    private var modeBinding: Binding<UUID?> {
        Binding(
            get: { plan.modeID(on: day) },
            set: { new in
                currentMode = new?.uuidString ?? ""
                if let new { ModeSchedule.set(day, to: new, in: context) }
                else if let s = schedules.first(where: { $0.date == day }) { context.delete(s) }
                Haptics.undo()
            })
    }
    private var entry: DayEntry? { entries.first }
    private var isRest: Bool { entry?.isRest ?? false }
    private var doneIDs: Set<PersistentIdentifier> {
        Set(completions.compactMap { $0.routine?.persistentModelID })
    }
    private var doneCount: Int { todays.filter { doneIDs.contains($0.persistentModelID) }.count }

    private var light: TrafficLight {
        plan.isVacation(day) ? .vacation
            : .from(done: doneCount, total: todays.count, isRest: isRest, green: green, yellow: yellow)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                TrafficLightHeader(light: light, done: doneCount, total: todays.count, day: day)

                if !modes.isEmpty { modeChips }

                if todays.isEmpty {
                    Text("오늘 할 루틴이 없어요 🍃\n루틴 탭에서 추가해 보세요.")
                        .font(.jua(.body))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .sticker()
                }

                ForEach(TimeSlot.allCases) { slot in
                    let items = todays.filter { $0.timeSlot == slot }
                    if !items.isEmpty {
                        let collapsed = collapsedSlots.contains(slot.rawValue)
                        VStack(alignment: .leading, spacing: 10) {
                            Button {
                                withAnimation(.snappy) { toggleCollapsed(slot) }
                                Haptics.tick()
                            } label: {
                                HStack {
                                    SectionLabel(title: slot.title, symbol: slot.symbol)
                                    if collapsed {
                                        Text("\(items.filter { doneIDs.contains($0.persistentModelID) }.count)/\(items.count)")
                                            .font(.jua(.caption)).foregroundStyle(Theme.ink.opacity(0.6))
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 12, weight: .black))
                                        .foregroundStyle(Theme.ink.opacity(0.6))
                                        .rotationEffect(.degrees(collapsed ? -90 : 0))
                                        .padding(.trailing, 6)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if !collapsed {
                                ForEach(items) { routine in
                                    SwipeToDelete(onDelete: { deleting = routine }) {
                                        RoutineRow(routine: routine, isDone: doneIDs.contains(routine.persistentModelID),
                                                   doneLevel: completion(of: routine)?.level,
                                                   valueText: completion(of: routine)?.value.map(routine.valueText)) {
                                            toggle(routine)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                TodoSection(day: day, todos: todos)

                HStack(spacing: 14) {
                    actionButton(isRest ? "휴식 해제" : "오늘은 휴식", symbol: "moon.zzz.fill") {
                        DayEntry.fetchOrCreate(day, in: context).isRest.toggle()
                        Haptics.undo()
                    }
                    actionButton("하루 회고", symbol: "square.and.pencil") { showReflection = true }
                }

                if let text = entry?.reflection, !text.isEmpty {
                    Text("“\(text)”")
                        .font(.jua(.callout))
                        .foregroundStyle(Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .sticker(tint: theme.accentColor.opacity(0.12), radius: 18, depth: 3)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { PaperBackground().ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar)
        .animation(.default, value: light)
        .overlay { if showConfetti { ConfettiView().ignoresSafeArea() } }
        .onChange(of: doneCount) { old, new in
            // 체크로 오늘 루틴이 전부 끝난 순간에만 (휴식·휴가 제외)
            guard confettiOn, new > old, new == todays.count, !isRest, !plan.isVacation(day) else { return }
            showConfetti = true
            Task { try? await Task.sleep(for: .seconds(3)); showConfetti = false }
        }
        .task(id: "\(day)\(light)\(doneCount)\(todays.count)\(todays.map { "\($0.emoji)\($0.name)\(doneIDs.contains($0.persistentModelID))" })") {
            let items = todays.prefix(6).map { r in
                WidgetSnapshot.Item(emoji: r.emoji, name: r.name, done: doneIDs.contains(r.persistentModelID))
            }
            WidgetSnapshot(day: day, state: String(describing: light), done: doneCount, total: todays.count,
                           items: items, pro: Pro.isActive, theme: Theme.current.rawValue).save()
        }
        .task(id: day) { askCarryOver = !overdue.isEmpty }
        .alert("못 끝낸 할 일이 \(overdue.count)개 있어요", isPresented: $askCarryOver) {
            Button("오늘로 옮기기") { overdue.forEach { $0.date = day } }
            Button("놓아주기", role: .destructive) { overdue.forEach(context.delete) }
            Button("나중에", role: .cancel) {}
        } message: {
            Text("괜찮아요. 오늘 다시 해도 되고, 놓아줘도 돼요.")
        }
        .confirmationDialog("오늘 컨디션은 어때요?", isPresented: Binding(
            get: { levelPick != nil }, set: { if !$0 { levelPick = nil } }),
            titleVisibility: .visible, presenting: levelPick) { routine in
            ForEach(routine.definedLevels) { level in
                Button("\(level.title) · \(routine.text(for: level))") { complete(routine, level) }
            }
        } message: { routine in
            Text("\(routine.emoji) \(routine.name) — 어떤 단계든 완료예요.")
        }
        .confirmationDialog("루틴을 삭제할까요?", isPresented: Binding(
            get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible, presenting: deleting) { routine in
            Button("\(routine.emoji) \(routine.name) 삭제", role: .destructive) { context.delete(routine); Haptics.undo() }
        } message: { _ in
            Text("지금까지의 기록도 함께 사라져요. 잠깐 쉬고 싶다면 삭제 대신 '오늘은 휴식'을 써 보세요.")
        }
        .sheet(item: $numberEntry) { NumberEntrySheet(routine: $0, day: day, existing: completion(of: $0)) }
        .sheet(isPresented: $showReflection) { ReflectionSheet(day: day) }
    }

    private var modeChips: some View {
        VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    chip("전체", id: nil)
                    ForEach(modes) { chip("\($0.emoji) \($0.name)", id: $0.id) }
                }
                .padding(.trailing, 4).padding(.bottom, 4)
            }
            .contentMargins(.bottom, 0, for: .scrollContent)
            if plan.isScheduled(day) {
                Text("오늘은 예약된 모드예요.").font(.jua(.caption)).foregroundStyle(Theme.ink.opacity(0.6))
            }
        }
    }

    private func chip(_ title: String, id: UUID?) -> some View {
        let selected = plan.modeID(on: day) == id
        return Button { modeBinding.wrappedValue = id } label: {
            Text(title)
                .font(.jua(.subheadline))
                .foregroundStyle(selected ? Color.white : Theme.ink)
                .padding(.horizontal, 16).padding(.vertical, 9)
                .sticker(tint: selected ? theme.accentColor : nil, radius: 20, depth: selected ? 0 : 3)
        }
        .buttonStyle(StickerButtonStyle())
    }

    private func actionButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.jua(.subheadline))
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .sticker(radius: 18, depth: 3)
        }
        .buttonStyle(StickerButtonStyle())
    }

    private func completion(of routine: Routine) -> Completion? {
        completions.first { $0.routine?.persistentModelID == routine.persistentModelID }
    }

    private func toggleCollapsed(_ slot: TimeSlot) {
        var set = Set(collapsedSlots.split(separator: ",").map(String.init))
        if !set.insert(slot.rawValue).inserted { set.remove(slot.rawValue) }
        collapsedSlots = set.sorted().joined(separator: ",")
    }

    private func toggle(_ routine: Routine) {
        if routine.kind == .number { numberEntry = routine; return }
        if let existing = completion(of: routine) {
            context.delete(existing)
            Haptics.undo()
            return
        }
        let levels = routine.definedLevels
        if levels.count >= 2 { levelPick = routine } else { complete(routine, levels.first ?? .basic) }
    }

    private func complete(_ routine: Routine, _ level: Level) {
        context.insert(Completion(date: day, routine: routine, level: level))
        Haptics.done()
    }
}
