import SwiftUI
import SwiftData

/// 프로: 올해(1월 1일~오늘) 요약. 카드를 이미지로 공유할 수 있다.
struct YearReportView: View {
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]
    @Query private var completions: [Completion]
    @Query private var entries: [DayEntry]
    @Query private var schedules: [ModeSchedule]
    @Query private var vacations: [Vacation]
    @AppStorage(ModeKey.current) private var currentMode = ""
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen
    @Environment(\.colorScheme) private var scheme
    @Environment(\.appTheme) private var theme
    @State private var card: YearReportCard?
    @State private var image: Image?

    private func makeCard() -> YearReportCard {
        let cal = Calendar.current, today = Date().dayStart
        let plan = ModePlan(currentModeID: currentMode, schedules: schedules, vacations: vacations)
        let data = StatsData(routines: routines, completions: completions, entries: entries, plan: plan)
        let jan1 = cal.date(from: cal.dateComponents([.year], from: today)) ?? today
        let count = (cal.dateComponents([.day], from: jan1, to: today).day ?? 0) + 1
        let days = data.days(endingAt: today, count: count)
        let rated = days.filter { $0.rate != nil }

        let months = Dictionary(grouping: rated) { cal.component(.month, from: $0.date) }
            .mapValues { $0.compactMap(\.rate).reduce(0, +) / Double($0.count) }
        let best = data.routineStats(over: days).filter { $0.total >= 14 }.max { $0.percent < $1.percent }
        // 올해 안에서만 센 최장 연속 기록 (휴식·휴가·루틴 없는 날은 끊지도 늘리지도 않음, 아직 안 끝난 오늘은 끊지 않음)
        var run = 0, longest = 0
        for d in days where !d.isRest && !(d.total == 0 && d.done == 0) {
            if d.done > 0 { run += 1; longest = max(longest, run) } else if d.date != today { run = 0 }
        }

        return YearReportCard(
            year: cal.component(.year, from: today),
            average: rated.isEmpty ? nil : Int(rated.compactMap(\.rate).reduce(0, +) / Double(rated.count) * 100),
            recordedDays: days.filter { $0.done > 0 }.count,
            perfectDays: rated.filter { $0.total > 0 && $0.done == $0.total }.count,
            greenDays: rated.filter { Int(($0.rate ?? 0) * 100) >= green }.count,
            bestMonth: months.max { $0.value < $1.value }.map { ($0.key, Int($0.value * 100)) },
            bestRoutine: best.map { ("\($0.routine.emoji) \($0.routine.name)", $0.percent) },
            longestStreak: longest,
            reflections: entries.filter { cal.component(.year, from: $0.date) == cal.component(.year, from: today) && !$0.reflection.isEmpty }.count)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let card { card }
                if let card, let image {
                    ShareLink(item: image, preview: SharePreview("\(card.year) Routinize 리포트", image: image)) {
                        Label("이미지로 공유", systemImage: "square.and.arrow.up")
                            .font(.jua(.subheadline)).foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .sticker(radius: 18, depth: 3)
                    }
                }
            }
            .padding(20)
        }
        .background { PaperBackground().ignoresSafeArea() }
        .navigationTitle("올해 리포트")
        .navigationBarTitleDisplayMode(.inline)
        // 기록이 바뀔 때만 한 번 계산하고, 그 결과로 공유 이미지도 다시 만든다.
        .task(id: "\(completions.count)\(entries.count)\(routines.count)\(green)\(currentMode)\(scheme)\(theme)") {
            let made = makeCard()
            card = made
            let r = ImageRenderer(content: made.frame(width: 360).padding(20).background(theme.paper)
                .environment(\.colorScheme, scheme).environment(\.appTheme, theme))
            r.scale = 3
            image = r.uiImage.map(Image.init(uiImage:))
        }
    }
}

struct YearReportCard: View {
    let year: Int
    let average: Int?
    let recordedDays: Int
    let perfectDays: Int
    let greenDays: Int
    let bestMonth: (month: Int, percent: Int)?
    let bestRoutine: (name: String, percent: Int)?
    let longestStreak: Int
    let reflections: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(String(year))년의 나").font(.jua(.subheadline)).foregroundStyle(Theme.ink.opacity(0.65))
                Text(average.map { "평균 \($0)%" } ?? "아직 기록이 없어요").font(.jua(size: 34)).foregroundStyle(Theme.ink)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                tile("📅", "\(recordedDays)일", "기록한 날")
                tile("🌟", "\(perfectDays)일", "100% 달성")
                tile("🟢", "\(greenDays)일", "초록불")
                tile("🔥", "\(longestStreak)일", "최장 연속 기록")
            }
            if let bestMonth { line("🏆", "가장 잘한 달", "\(bestMonth.month)월 · \(bestMonth.percent)%") }
            if let bestRoutine { line("💪", "가장 꾸준한 루틴", "\(bestRoutine.name) · \(bestRoutine.percent)%") }
            if reflections > 0 { line("📝", "남긴 회고", "\(reflections)개") }
            Text("쉬어간 날도 다 괜찮아요. 내년에도 천천히 가요.")
                .font(.jua(.footnote)).foregroundStyle(Theme.ink.opacity(0.65))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sticker(tint: TrafficLight.green.color.opacity(0.22), radius: 28, depth: 5)
    }

    private func tile(_ emoji: String, _ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(emoji)
            Text(value).font(.jua(.title3)).foregroundStyle(Theme.ink)
            Text(label).font(.jua(.caption)).foregroundStyle(Theme.ink.opacity(0.65))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .sticker(radius: 16, depth: 2)
    }

    private func line(_ emoji: String, _ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("\(emoji) \(title)").font(.jua(.subheadline)).foregroundStyle(Theme.ink.opacity(0.65))
            Spacer(minLength: 8)
            Text(value).font(.jua(.subheadline)).foregroundStyle(Theme.ink).multilineTextAlignment(.trailing)
        }
    }
}
