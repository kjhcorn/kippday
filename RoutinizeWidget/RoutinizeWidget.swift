import WidgetKit
import SwiftUI

struct TodayEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, snapshot: .init(day: .now, state: "green", done: 2, total: 5))
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now, snapshot: WidgetSnapshot.load() ?? placeholder(in: context).snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let midnight = Calendar.current.startOfDay(for: .now).addingTimeInterval(24 * 3600)
        completion(Timeline(entries: [TodayEntry(date: .now, snapshot: WidgetSnapshot.load())], policy: .after(midnight)))
    }
}

struct RoutinizeWidgetView: View {
    let entry: TodayEntry

    /// 앱이 오늘 갱신하지 않았으면(자정 이후 등) 중립 상태로 보여준다.
    private var snap: WidgetSnapshot? {
        guard let s = entry.snapshot, Calendar.current.isDateInToday(s.day) else { return nil }
        return s
    }

    private var color: Color {
        switch snap?.state {
        case "green": Color(red: 0.36, green: 0.72, blue: 0.45)
        case "yellow": Color(red: 0.96, green: 0.76, blue: 0.27)
        case "red": Color(red: 0.90, green: 0.45, blue: 0.40)
        default: .gray
        }
    }

    private var message: String {
        guard let s = snap else { return "앱을 열어 확인해요" }
        if s.state == "rest" { return "오늘은 휴식 🌙" }
        if s.state == "vacation" { return "휴가 중 🏖️" }
        if s.total == 0 { return "오늘은 비어 있어요" }
        let left = s.total - s.done
        return left == 0 ? "모두 했어요 🎉" : "남은 루틴 \(left)개"
    }

    var body: some View {
        VStack(spacing: 10) {
            Circle().fill(color.gradient).frame(width: 56, height: 56)
            Text(message).font(.subheadline.weight(.medium)).multilineTextAlignment(.center)
            if let s = snap, s.total > 0, s.state != "rest", s.state != "vacation" {
                Text("\(s.done)/\(s.total)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

@main
struct RoutinizeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RoutinizeWidget", provider: Provider()) { entry in
            RoutinizeWidgetView(entry: entry)
        }
        .configurationDisplayName("오늘의 루틴")
        .description("오늘의 신호등 색과 남은 루틴 개수를 보여줘요.")
        .supportedFamilies([.systemSmall])
    }
}
