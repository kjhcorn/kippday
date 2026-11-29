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

/// 앱 Theme 와 같은 값 (위젯은 앱 코드를 못 가져와서 필요한 만큼만 복사)
private enum Sticker {
    static let ink = Color(light: (0.20, 0.14, 0.11), dark: (0.96, 0.93, 0.88))
    static let shadow = Color(light: (0.20, 0.14, 0.11), dark: (0.96, 0.93, 0.88)).opacity(0.3)
    static let card = Color(light: (1.00, 0.99, 0.96), dark: (0.19, 0.16, 0.14))

    static func jua(_ size: CGFloat) -> Font { .custom("Jua", size: size) }

    /// 위젯 프로세스는 앱과 별개라 글꼴을 직접 등록해야 한다.
    static let registerFont: Void = {
        if let url = Bundle.main.url(forResource: "Jua-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
}

private extension Color {
    init(light: (Double, Double, Double), dark: (Double, Double, Double)) {
        self.init(uiColor: UIColor { t in
            let c = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}

struct RoutinizeWidgetView: View {
    let entry: TodayEntry
    @Environment(\.widgetFamily) private var family

    init(entry: TodayEntry) {
        _ = Sticker.registerFont
        self.entry = entry
    }

    /// 앱이 오늘 갱신하지 않았으면(자정 이후 등) 중립 상태로 보여준다.
    private var snap: WidgetSnapshot? {
        guard let s = entry.snapshot, Calendar.current.isDateInToday(s.day) else { return nil }
        return s
    }

    private var isPro: Bool { entry.snapshot?.pro ?? false }
    private var paper: Color { AppTheme(rawValue: entry.snapshot?.theme ?? "")?.paper ?? AppTheme.cream.paper }
    private var state: String { snap?.state ?? "none" }
    private var sleepy: Bool { state == "rest" || state == "vacation" }

    private var color: Color {
        switch state {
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
        VStack(spacing: 8) {
            face.frame(width: 60, height: 60)
            Text(message)
                .font(Sticker.jua(15)).foregroundStyle(Sticker.ink)
                .multilineTextAlignment(.center).minimumScaleFactor(0.8)
            if showsProgress, let s = snap { progress(s) }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { stickerCard }
    }

    /// 프로: 왼쪽엔 신호등 친구, 오른쪽엔 오늘 루틴 목록
    private var medium: some View {
        HStack(spacing: 14) {
            VStack(spacing: 8) {
                face.frame(width: 64, height: 64)
                Text(message).font(Sticker.jua(13)).foregroundStyle(Sticker.ink)
                    .multilineTextAlignment(.center).minimumScaleFactor(0.7)
            }
            .frame(width: 104)
            VStack(alignment: .leading, spacing: 5) {
                if let items = snap?.items, !items.isEmpty {
                    ForEach(Array(items.prefix(4).enumerated()), id: \.offset) { _, item in
                        HStack(spacing: 6) {
                            Image(systemName: item.done ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.done ? Color(red: 0.36, green: 0.72, blue: 0.45) : Sticker.ink.opacity(0.5))
                            Text("\(item.emoji) \(item.name)").font(Sticker.jua(14)).foregroundStyle(Sticker.ink)
                                .lineLimit(1).strikethrough(item.done, color: Sticker.ink.opacity(0.5))
                        }
                    }
                    if let s = snap, s.total > items.count {
                        Text("외 \(s.total - items.count)개").font(Sticker.jua(12)).foregroundStyle(Sticker.ink.opacity(0.6))
                    }
                } else {
                    Text("오늘 표시할 루틴이 없어요").font(Sticker.jua(14)).foregroundStyle(Sticker.ink.opacity(0.6))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { stickerCard }
    }

    private var locked: some View {
        VStack(spacing: 6) {
            Text("🔒").font(.system(size: 28))
            Text("중형 위젯은 프로 기능이에요").font(Sticker.jua(15)).foregroundStyle(Sticker.ink)
            Text("앱의 설정에서 프로를 시작해 보세요").font(Sticker.jua(12)).foregroundStyle(Sticker.ink.opacity(0.6))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { stickerCard }
    }

    private var lockedLock: some View {
        VStack(spacing: 2) { Image(systemName: "lock.fill"); Text("프로").font(Sticker.jua(11)) }
    }

    private var circular: some View {
        let s = snap
        return Gauge(value: Double(s?.done ?? 0), in: 0...Double(max(s?.total ?? 1, 1))) {
            Text("루틴").font(Sticker.jua(10))
        } currentValueLabel: {
            Text(s.map { sleepy || $0.total == 0 ? "–" : "\($0.done)/\($0.total)" } ?? "–").font(Sticker.jua(13))
        }
        .gaugeStyle(.accessoryCircular)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(message).font(Sticker.jua(14))
            ForEach(Array((snap?.items ?? []).filter { !$0.done }.prefix(2).enumerated()), id: \.offset) { _, item in
                Text("\(item.emoji) \(item.name)").font(Sticker.jua(12)).lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// 앱 카드처럼 색이 살짝 얹힌 종이 위에, 밀린 그림자 + 굵은 외곽선
    private var stickerCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22).fill(Sticker.shadow).offset(x: 3, y: 3)
            RoundedRectangle(cornerRadius: 22).fill(Sticker.card)
            RoundedRectangle(cornerRadius: 22).fill(color.opacity(0.28))
        }
        .overlay { RoundedRectangle(cornerRadius: 22).stroke(Sticker.ink, lineWidth: 2) }
        .padding(.trailing, 3).padding(.bottom, 3)
        .padding(8)
    }

    private func progress(_ s: WidgetSnapshot) -> some View {
        HStack(spacing: 6) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Sticker.card)
                    Capsule().fill(color).frame(width: max(8, g.size.width * CGFloat(s.done) / CGFloat(s.total)))
                }
                .overlay { Capsule().stroke(Sticker.ink, lineWidth: 1.5) }
            }
            .frame(height: 10)
            Text("\(s.done)/\(s.total)").font(Sticker.jua(12)).foregroundStyle(Sticker.ink)
        }
        .padding(.horizontal, 6)
    }

    /// 앱 MoodFace 를 줄여 옮긴 얼굴
    private var face: some View {
        GeometryReader { g in
            let w = g.size.width
            let stroke = StrokeStyle(lineWidth: 2.5, lineCap: .round)
            ZStack {
                Circle().fill(color)
                Circle().stroke(Sticker.ink, lineWidth: 2.5)
                ForEach([-1.0, 1.0], id: \.self) { side in
                    Group {
                        if sleepy {
                            Circle().trim(from: 0, to: 0.5).stroke(Sticker.ink, style: stroke).frame(width: w * 0.13, height: w * 0.13)
                        } else {
                            Circle().fill(Sticker.ink).frame(width: w * 0.1, height: w * 0.1)
                        }
                    }
                    .position(x: w * (0.5 + 0.17 * side), y: w * 0.42)
                }
                if state == "green" {
                    ForEach([-1.0, 1.0], id: \.self) { side in
                        Circle().fill(Color.pink.opacity(0.4)).frame(width: w * 0.13)
                            .position(x: w * (0.5 + 0.27 * side), y: w * 0.58)
                    }
                }
                mouth(w).stroke(Sticker.ink, style: stroke)
            }
        }
    }

    private func mouth(_ w: CGFloat) -> Path {
        Path { p in
            switch state {
            case "green":
                p.move(to: CGPoint(x: w * 0.34, y: w * 0.58))
                p.addQuadCurve(to: CGPoint(x: w * 0.66, y: w * 0.58), control: CGPoint(x: w * 0.5, y: w * 0.82))
            case "red":
                p.addEllipse(in: CGRect(x: w * 0.45, y: w * 0.63, width: w * 0.1, height: w * 0.1))
            case "rest", "vacation":
                p.move(to: CGPoint(x: w * 0.42, y: w * 0.64))
                p.addQuadCurve(to: CGPoint(x: w * 0.58, y: w * 0.64), control: CGPoint(x: w * 0.5, y: w * 0.72))
            default:
                p.move(to: CGPoint(x: w * 0.38, y: w * 0.66))
                p.addLine(to: CGPoint(x: w * 0.62, y: w * 0.66))
            }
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
        .description("오늘의 신호등 친구와 남은 루틴을 보여줘요. 중형·잠금화면은 프로 기능이에요.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}
