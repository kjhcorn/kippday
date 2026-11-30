import SwiftUI
import SwiftData

struct BadgesView: View {
    @Environment(\.appTheme) private var theme
    @Query private var routines: [Routine]
    @Query private var completions: [Completion]
    @Query private var entries: [DayEntry]
    @Query private var schedules: [ModeSchedule]
    @Query private var vacations: [Vacation]
    @Query private var earned: [EarnedBadge]
    @AppStorage(ModeKey.current) private var currentMode = ""
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen

    private var progress: BadgeProgress {
        BadgeEngine.progress(routines: routines, completions: completions, entries: entries,
                             plan: ModePlan(currentModeID: currentMode, schedules: schedules, vacations: vacations),
                             green: green)
    }

    var body: some View {
        let p = progress
        List {
            Section {
                LabeledContent("초록불 연속", value: "\(p.currentGreen)일 (최고 \(p.bestGreen)일)")
                LabeledContent("기록 연속", value: "\(p.currentRecord)일 (최고 \(p.bestRecord)일)")
            } footer: {
                Text("휴식, 휴가, 루틴이 없는 날은 연속 기록을 끊지 않아요.")
            }

            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(Badge.allCases) { badge in
                        card(badge, date: earned.first { $0.id == badge.rawValue }?.earnedAt)
                    }
                }
                .padding(.vertical, 4)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
        .warmBackground()
        .navigationTitle("배지")
    }

    private func card(_ badge: Badge, date: Date?) -> some View {
        VStack(spacing: 6) {
            Text(badge.emoji).font(.jua(size: 36)).grayscale(date == nil ? 1 : 0).opacity(date == nil ? 0.35 : 1)
            Text(badge.title).font(.jua(.subheadline))
            Text(badge.detail).font(.jua(.caption2)).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if let date { Text(date.formatted(.dateTime.month().day())).font(.jua(.caption2)).foregroundStyle(theme.accentColor) }
        }
        .frame(maxWidth: .infinity, minHeight: 140)
        .padding(10)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))
    }
}
