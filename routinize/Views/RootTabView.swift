import SwiftUI
import SwiftData

struct RootTabView: View {
    @Query private var routines: [Routine]
    @Query private var schedules: [ModeSchedule]
    @Query private var vacations: [Vacation]
    @Query private var completions: [Completion]
    @Query private var entries: [DayEntry]
    @Query private var earned: [EarnedBadge]
    @Environment(\.modelContext) private var context
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen
    @State private var newBadges: [Badge] = []
    @SceneStorage("tab") private var tab: AppTab = .today
    /// 읽기만 해도 앱 복귀 때 body 가 다시 계산돼서, 날짜가 바뀌었으면 알림이 다시 등록된다.
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Pro.key) private var pro = false
    @AppStorage(ModeKey.current) private var currentMode = ""
    @AppStorage(NotifKey.morningOn) private var morningOn = false
    @AppStorage(NotifKey.morningMinutes) private var morningMinutes = NotifKey.defaultMorning
    @AppStorage(NotifKey.eveningOn) private var eveningOn = false
    @AppStorage(NotifKey.eveningMinutes) private var eveningMinutes = NotifKey.defaultEvening

    /// 알림에 영향을 주는 값이 하나라도 바뀌면 달라지는 문자열
    private var signature: String {
        _ = scenePhase
        let today = Date().dayStart
        return routines.map { "\($0.id)\($0.name)\($0.emoji)\($0.weekdays)\($0.reminderMinutes ?? -1)\($0.nagMinutes ?? -1)\($0.modeIDs)" }.joined()
            + schedules.map { "\($0.date)\($0.modeID)" }.joined()
            + vacations.map { "\($0.start)\($0.end)" }.joined() + currentMode
            + "\(today)\(pro)" + completions.filter { $0.date == today }.compactMap { $0.routine?.id.uuidString }.sorted().joined()
            + "\(morningOn)\(morningMinutes)\(eveningOn)\(eveningMinutes)"
    }

    var body: some View {
        Group {
            switch tab {
            case .today: TodayView()
            case .planner: PlannerView()
            case .stats: StatsView()
            case .routines: RoutineListView()
            case .settings: SettingsView()
            }
        }
        // safeAreaInset 은 NavigationStack 안쪽 스크롤뷰까지 전달되지 않아서, 탭 바 높이만큼 스크롤 여백을 직접 준다
        #if DEBUG
        .onAppear { ScreenshotSeed.run(context) { tab = $0 } }
        #endif
        .contentMargins(.bottom, 76, for: .scrollContent)
        .overlay(alignment: .bottom) { FloatingTabBar(selection: $tab) }
        .font(.jua())
        .task(id: "\(completions.count)\(entries.map { "\($0.isRest)\($0.reflection.isEmpty)" })\(routines.count)\(vacations.count)\(schedules.count)\(green)") {
            evaluateBadges()
        }
        .alert("새 배지를 받았어요! 🎉", isPresented: Binding(get: { !newBadges.isEmpty }, set: { if !$0 { newBadges = [] } })) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(newBadges.map { "\($0.emoji) \($0.title)" }.joined(separator: "\n"))
        }
        .task(id: signature) { await Notifications.sync(routines, plan: ModePlan(currentModeID: currentMode, schedules: schedules, vacations: vacations)) }
    }

    private func evaluateBadges() {
        let plan = ModePlan(currentModeID: currentMode, schedules: schedules, vacations: vacations)
        let result = BadgeEngine.progress(routines: routines, completions: completions, entries: entries, plan: plan, green: green)
        let have = Set(earned.map(\.id))
        let fresh = Badge.allCases.filter { result.earned.contains($0) && !have.contains($0.rawValue) }
        fresh.forEach { context.insert(EarnedBadge(id: $0.rawValue)) }
        if !fresh.isEmpty { newBadges = fresh }
    }
}

enum AppTab: String, CaseIterable {
    case today, planner, stats, routines, settings

    var title: String {
        switch self {
        case .today: "오늘"
        case .planner: "플래너"
        case .stats: "통계"
        case .routines: "루틴"
        case .settings: "설정"
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max.fill"
        case .planner: "calendar.day.timeline.left"
        case .stats: "chart.bar.fill"
        case .routines: "list.bullet"
        case .settings: "gearshape.fill"
        }
    }
}

/// 화면 아래에 떠 있는 스티커 탭 바. 선택된 탭만 라벨이 펼쳐진다.
private struct FloatingTabBar: View {
    @Environment(\.appTheme) private var theme
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 6) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                let on = selection == tab
                Button {
                    withAnimation(.spring(duration: 0.35, bounce: 0.35)) { selection = tab }
                    Haptics.undo()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: tab.symbol).font(.system(size: 17, weight: .bold))
                        if on { Text(tab.title).font(.jua(.subheadline)) }
                    }
                    .foregroundStyle(on ? Color.white : Theme.ink)
                    .padding(.horizontal, on ? 16 : 14).padding(.vertical, 10)
                    .background { if on { Capsule().fill(theme.accentColor).overlay { Capsule().stroke(Theme.ink, lineWidth: 2) } } }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
            }
        }
        .padding(6)
        .sticker(radius: 30, depth: 4)
        .padding(.bottom, 6)
    }
}
