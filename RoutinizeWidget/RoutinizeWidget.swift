import WidgetKit
import SwiftUI
import CoreText

struct TodayEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry {
        TodayEntry(date: .now, snapshot: .init(day: .now, state: "green", done: 2, total: 4, items: [
            .init(emoji: "💧", name: "물 마시기", done: true), .init(emoji: "🏃", name: "산책", done: true),
            .init(emoji: "📖", name: "책 읽기", done: false), .init(emoji: "🧘", name: "스트레칭", done: false)], pro: true))
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now, snapshot: WidgetSnapshot.load() ?? placeholder(in: context).snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let midnight = Calendar.current.startOfDay(for: .now).addingTimeInterval(24 * 3600)
        completion(Timeline(entries: [TodayEntry(date: .now, snapshot: WidgetSnapshot.load())], policy: .after(midnight)))
    }
}

/// 위젯 프로세스는 앱과 별개라 글꼴을 직접 등록해야 한다.
private let registerFont: Void = {
    if let url = Bundle.main.url(forResource: "Jua-Regular", withExtension: "ttf") {
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}()

struct RoutinizeWidgetView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    init(entry: TodayEntry) {
        _ = registerFont
        self.entry = entry
    }

    /// 앱이 오늘 갱신하지 않았으면(자정 이후 등) 중립 상태로 보여준다.
    private var snap: WidgetSnapshot? {
        guard let s = entry.snapshot, Calendar.current.isDateInToday(s.day) else { return nil }
        return s
    }

    private var isPro: Bool { entry.snapshot?.pro ?? false }
    private var paper: Color { AppTheme(rawValue: entry.snapshot?.theme ?? "")?.paper ?? AppTheme.cream.paper }
    private var light: TrafficLight { TrafficLight(rawValue: snap?.state ?? "") ?? .none }
    private var sleepy: Bool { light == .rest || light == .vacation }
    private var color: Color { light.color }

    private var message: String {
        guard let s = snap else { return "앱을 열어 확인해요" }
        if s.state == "rest" { return "오늘은 휴식 🌙" }
        if s.state == "vacation" { return "휴가 중 🏖️" }
        if s.total == 0 { return "오늘은 비어 있어요" }
        let left = s.total - s.done
        return left == 0 ? "모두 했어요 🎉" : "남은 루틴 \(left)개"
    }

    private var showsProgress: Bool {
        guard let s = snap else { return false }
        return s.total > 0 && !sleepy
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: small
            case .systemMedium: isPro ? AnyView(medium) : AnyView(locked)
            case .accessoryCircular: isPro ? AnyView(circular) : AnyView(lockedLock)
            case .accessoryRectangular: isPro ? AnyView(rectangular) : AnyView(lockedLock)
            default: small
            }
        }
        .containerBackground(paper, for: .widget)
    }

    private var small: some View {
        VStack(spacing: 5) {
            MoodFace(light: light).frame(width: 56, height: 56)
            Text(message)
                .font(.jua(size: 15)).foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center).minimumScaleFactor(0.8)
            if showsProgress, let s = snap { progress(s) }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { stickerCard }
    }

    /// 프로: 왼쪽엔 신호등 친구, 오른쪽엔 오늘 루틴 목록
    private var medium: some View {
        HStack(spacing: 14) {
            VStack(spacing: 8) {
                MoodFace(light: light).frame(width: 64, height: 64)
                Text(message).font(.jua(size: 13)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.7)
            }
            .frame(width: 104)
            VStack(alignment: .leading, spacing: 5) {
                if let items = snap?.items, !items.isEmpty {
                    ForEach(Array(items.prefix(4).enumerated()), id: \.offset) { _, item in
                        HStack(spacing: 6) {
                            Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.done ? TrafficLight.green.color : Theme.ink.opacity(0.5))
                            Text("\(item.emoji) \(item.name)").font(.jua(size: 14)).foregroundStyle(Theme.ink)
                                .lineLimit(1).strikethrough(item.done, color: Theme.ink.opacity(0.5))
                        }
                    }
                    if let s = snap, s.total > items.count {
                        Text("외 \(s.total - items.count)개").font(.jua(size: 12)).foregroundStyle(Theme.ink.opacity(0.6))
                    }
                } else {
                    Text("오늘 표시할 루틴이 없어요").font(.jua(size: 14)).foregroundStyle(Theme.ink.opacity(0.6))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { stickerCard }
    }

    private var locked: some View {
        VStack(spacing: 6) {
            Text("🔒").font(.system(size: 28))
            Text("중형 위젯은 프로 기능이에요").font(.jua(size: 15)).foregroundStyle(Theme.ink)
            Text("앱의 설정에서 프로를 시작해 보세요").font(.jua(size: 12)).foregroundStyle(Theme.ink.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { stickerCard }
    }

    private var lockedLock: some View {
        VStack(spacing: 2) { Image(systemName: "lock.fill"); Text("프로").font(.jua(size: 11)) }
    }

    private var circular: some View {
        let s = snap
        return Gauge(value: Double(s?.done ?? 0), in: 0...Double(max(s?.total ?? 1, 1))) {
            Text("루틴").font(.jua(size: 10))
        } currentValueLabel: {
            Text(s.map { sleepy || $0.total == 0 ? "–" : "\($0.done)/\($0.total)" } ?? "–").font(.jua(size: 13))
        }
        .gaugeStyle(.accessoryCircular)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(message).font(.jua(size: 14))
            ForEach(Array((snap?.items ?? []).filter { !$0.done }.prefix(2).enumerated()), id: \.offset) { _, item in
                Text("\(item.emoji) \(item.name)").font(.jua(size: 12)).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }

    /// 앱 카드처럼 색이 살짝 얹힌 종이 위에, 밀린 그림자 + 굵은 외곽선
    private var stickerCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22).fill(Theme.shadowInk).offset(x: 3, y: 3)
            RoundedRectangle(cornerRadius: 22).fill(Theme.card)
            RoundedRectangle(cornerRadius: 22).fill(color.opacity(0.28))
        }
        .overlay { RoundedRectangle(cornerRadius: 22).stroke(Theme.ink, lineWidth: 2) }
        .padding(.trailing, 3).padding(.bottom, 3)
        .padding(8)
    }

    private func progress(_ s: WidgetSnapshot) -> some View {
        HStack(spacing: 6) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.card)
                    Capsule().fill(color).frame(width: max(8, g.size.width * CGFloat(s.done) / CGFloat(s.total)))
                }
                .overlay { Capsule().stroke(Theme.ink, lineWidth: 1.5) }
            }
            .frame(height: 10)
            Text("\(s.done)/\(s.total)").font(.jua(size: 12)).foregroundStyle(Theme.ink).fixedSize()
        }
    }
}

@main
struct RoutinizeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RoutinizeWidget", provider: Provider()) { entry in
            RoutinizeWidgetView(entry: entry)
        }
        .configurationDisplayName("오늘의 루틴")
        .description(Sales.proEnabled ? "오늘의 신호등 친구와 남은 루틴을 보여줘요. 중형·잠금화면은 프로 기능이에요." : "오늘의 신호등 친구와 남은 루틴을 보여줘요.")
        .supportedFamilies(Sales.proEnabled ? [.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular] : [.systemSmall])
        .contentMarginsDisabled() // 스티커 카드가 위젯 네모에 꽉 차게. 잠금화면용 뷰는 직접 여백을 준다.
    }
}
