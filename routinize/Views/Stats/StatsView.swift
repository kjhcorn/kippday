import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Environment(\.appTheme) private var theme
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]
    @Query private var completions: [Completion]
    @Query private var entries: [DayEntry]
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen
    @AppStorage(TrafficKey.yellow) private var yellow = TrafficKey.defaultYellow
    @Query private var schedules: [ModeSchedule]
    @Query private var vacations: [Vacation]
    @AppStorage(ModeKey.current) private var currentMode = ""
    @State private var weekly = true
    @State private var showPro = false
    @State private var showYear = false
    @AppStorage(Pro.key) private var pro = false

    private var data: StatsData { StatsData(routines: routines, completions: completions, entries: entries,
                  plan: ModePlan(currentModeID: currentMode, schedules: schedules, vacations: vacations)) }

    private func light(_ s: DayStat) -> TrafficLight {
        .from(done: s.done, total: s.total, isRest: s.isRest, green: green, yellow: yellow)
    }

    var body: some View {
        let data = data
        let days = data.days(endingAt: Date().dayStart, count: weekly ? 7 : 30)
        let rated = days.compactMap(\.rate)
        let restCount = days.filter(\.isRest).count

        NavigationStack {
            List {
                Section {
                    if pro || Sales.proEnabled {
                        Picker("기간", selection: Binding(get: { weekly }, set: { if $0 || pro { weekly = $0 } else { showPro = true } })) {
                            Text("주간").tag(true)
                            Text("월간").tag(false)
                        }
                        .pickerStyle(.segmented)
                    }

                    if rated.isEmpty {
                        ContentUnavailableView("아직 기록이 없어요", systemImage: "chart.bar")
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("평균 \(Int(rated.reduce(0, +) / Double(rated.count) * 100))%")
                                .font(.title2.bold())
                            if restCount > 0 {
                                Text("휴식·휴가 \(restCount)일은 계산에서 뺐어요")
                                    .font(.jua(.caption)).foregroundStyle(.secondary)
                            }
                        }
                        dailyChart(days)
                    }
                } header: {
                    Text(weekly ? "최근 7일" : "최근 30일")
                }

                let perRoutine = data.routineStats(over: days)
                if !perRoutine.isEmpty {
                    Section("루틴별 달성률") { routineChart(perRoutine) }
                }

                let levels = data.levelCounts(over: days)
                let levelTotal = levels.reduce(0) { $0 + $1.count }
                if levelTotal > 0 {
                    Section("단계별 비율") { levelChart(levels, total: levelTotal) }
                }

                ForEach(data.valueSeries(over: days)) { series in
                    Section("\(series.routine.emoji) \(series.routine.name)") { valueChart(series) }
                }

                if pro || Sales.proEnabled {
                    Section {
                        Button { if pro { showYear = true } else { showPro = true } } label: {
                            Label(pro ? "올해 리포트 보기" : "올해 리포트 (프로)", systemImage: "book.pages")
                        }
                    }
                }

                Section("캘린더") { MonthCalendar(data: data, light: light) }
            }
            .warmBackground()
            .navigationTitle("통계")
            .sheet(isPresented: $showPro) { ProSheet() }
            .navigationDestination(isPresented: $showYear) { YearReportView() }
        }
    }

    private func dailyChart(_ days: [DayStat]) -> some View {
        Chart(days) { s in
            if let rate = s.rate {
                BarMark(x: .value("날짜", s.date, unit: .day), y: .value("달성률", rate * 100))
                    .foregroundStyle(light(s).color)
                    .cornerRadius(4)
            }
        }
        .chartYScale(domain: 0...100)
        .chartYAxis { AxisMarks(values: [0, 50, 100]) }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: weekly ? 1 : 7)) {
                AxisValueLabel(format: weekly ? .dateTime.weekday(.narrow) : .dateTime.month().day())
            }
        }
        .environment(\.locale, Locale(identifier: "ko_KR"))
        .frame(height: 180)
    }

    private func valueChart(_ series: ValueSeries) -> some View {
        let values = series.points.map(\.value)
        let average = values.reduce(0, +) / Double(values.count)
        return VStack(alignment: .leading, spacing: 8) {
            Text("최근 \(series.routine.valueText(values.last ?? 0)) · 평균 \(series.routine.valueText(average))")
                .font(.jua(.subheadline)).foregroundStyle(.secondary)
            Chart(series.points) { p in
                LineMark(x: .value("날짜", p.date, unit: .day), y: .value(series.routine.name, p.value))
                    .foregroundStyle(theme.accentColor)
                    .interpolationMethod(.monotone)
                PointMark(x: .value("날짜", p.date, unit: .day), y: .value(series.routine.name, p.value))
                    .foregroundStyle(theme.accentColor)
            }
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: weekly ? 1 : 7)) {
                    AxisValueLabel(format: weekly ? .dateTime.weekday(.narrow) : .dateTime.month().day())
                }
            }
            .environment(\.locale, Locale(identifier: "ko_KR"))
            .frame(height: 160)
        }
        .padding(.vertical, 4)
    }

    private func levelChart(_ levels: [(level: Level, count: Int)], total: Int) -> some View {
        HStack(spacing: 20) {
            Chart(levels, id: \.level) { item in
                SectorMark(angle: .value("횟수", item.count), innerRadius: .ratio(0.6), angularInset: 1.5)
                    .foregroundStyle(item.level.color)
                    .cornerRadius(3)
            }
            .frame(width: 110, height: 110)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(levels, id: \.level) { item in
                    HStack(spacing: 8) {
                        Circle().fill(item.level.color).frame(width: 10, height: 10)
                        Text(item.level.title)
                        Spacer()
                        Text("\(item.count * 100 / total)% · \(item.count)회").foregroundStyle(.secondary)
                    }
                    .font(.jua(.subheadline))
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func routineChart(_ stats: [RoutineStat]) -> some View {
        VStack(spacing: 12) {
            ForEach(stats) { s in
                HStack(spacing: 10) {
                    Text("\(s.routine.emoji) \(s.routine.name)")
                        .font(.jua(.subheadline)).lineLimit(1)
                        .frame(width: 110, alignment: .leading)
                    Capsule().fill(Color.secondary.opacity(0.15))
                        .overlay(alignment: .leading) {
                            GeometryReader { g in
                                Capsule().fill(theme.accentColor).frame(width: g.size.width * CGFloat(s.percent) / 100)
                            }
                        }
                        .frame(height: 12)
                    Text("\(s.percent)%").font(.jua(.caption)).foregroundStyle(.secondary)
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct MonthCalendar: View {
    @Environment(\.appTheme) private var theme
    let data: StatsData
    let light: (DayStat) -> TrafficLight
    @State private var month = Calendar.current.dateInterval(of: .month, for: Date())!.start

    private var cal: Calendar { .current }
    private var isCurrentMonth: Bool { cal.isDate(month, equalTo: Date(), toGranularity: .month) }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button("이전 달", systemImage: "chevron.left") { shift(-1) }
                Spacer()
                Text(month.formatted(.dateTime.year().month().locale(Locale(identifier: "ko_KR")))).font(.jua(.headline))
                Spacer()
                Button("다음 달", systemImage: "chevron.right") { shift(1) }.disabled(isCurrentMonth)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                ForEach(Weekday.names, id: \.self) { Text($0).font(.jua(.caption)).foregroundStyle(.secondary) }
                ForEach(0..<leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 34) }
                ForEach(monthDays, id: \.self) { day in cell(day) }
            }
        }
        .padding(.vertical, 4)
    }

    private var leadingBlanks: Int { cal.component(.weekday, from: month) - 1 }
    private var monthDays: [Date] {
        let n = cal.range(of: .day, in: .month, for: month)?.count ?? 30
        return (0..<n).compactMap { cal.date(byAdding: .day, value: $0, to: month) }
    }

    private func cell(_ day: Date) -> some View {
        let l = light(data.stat(on: day))
        return Text("\(cal.component(.day, from: day))")
            .font(.jua(.callout))
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(l == .none ? Color.clear : l.color.opacity(0.45), in: Circle())
            .overlay { if cal.isDateInToday(day) { Circle().stroke(theme.accentColor, lineWidth: 2) } }
    }

    private func shift(_ by: Int) {
        month = cal.date(byAdding: .month, value: by, to: month) ?? month
    }
}
