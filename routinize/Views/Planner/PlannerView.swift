import SwiftUI
import SwiftData

/// 10분 플래너: 왼쪽 6칸 = 계획, 오른쪽 6칸 = 실제. 한 줄이 1시간.
struct PlannerView: View {
    @Environment(\.appTheme) private var theme
    @State private var day = Date().dayStart
    @State private var tool: Tool = .paint(0)
    @State private var editingLabels = false
    @State private var showPro = false
    @AppStorage(Pro.key) private var pro = false
    @Query(sort: \PlannerLabel.sortOrder) private var labels: [PlannerLabel]
    @Environment(\.modelContext) private var context

    enum Tool: Hashable {
        case erase
        /// PlannerLabel.key
        case paint(Int)
    }

    private var ko: Locale { Locale(identifier: "ko_KR") }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            PlannerGrid(day: day, tool: tool, labels: labels)
        }
        .background { PaperBackground().ignoresSafeArea() }
        .task { PlannerLabel.seedIfNeeded(in: context) }
        .sheet(isPresented: $editingLabels) { PlannerLabelsSheet() }
        .sheet(isPresented: $showPro) { ProSheet() }
        // 선택한 카테고리가 삭제되면 다른 카테고리(없으면 지우개)로 바꾼다
        .onChange(of: labels.map(\.key)) { _, keys in
            if case .paint(let k) = tool, !keys.contains(k) { tool = keys.first.map { .paint($0) } ?? .erase }
        }
    }

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                step("chevron.left", -1)
                VStack(alignment: .leading, spacing: 0) {
                    Text(day.formatted(.dateTime.month().day().weekday(.abbreviated).locale(ko)))
                        .font(.jua(size: 24))
                        .foregroundStyle(Theme.ink)
                    Text("10분 플래너").font(.jua(.caption))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                }
                step("chevron.right", 1)
                Spacer()
                if pro || Sales.proEnabled {
                    Button { if pro { editingLabels = true } else { showPro = true } } label: {
                        Image(systemName: "paintpalette.fill").font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.ink).frame(width: 34, height: 34)
                            .sticker(radius: 17, depth: 2)
                    }
                    .buttonStyle(StickerButtonStyle())
                    .accessibilityLabel("카테고리 편집")
                }
                if !Calendar.current.isDateInToday(day) {
                    Button("오늘") { day = Date().dayStart }
                        .font(.jua(.subheadline))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .sticker(radius: 16, depth: 2)
                        .buttonStyle(StickerButtonStyle())
                }
            }

            HStack(spacing: 8) {
                eraser
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(labels) { chip("\($0.emoji) \($0.name)", .paint($0.key), tint: $0.color) }
                    }
                    .padding(.trailing, 4).padding(.bottom, 4)
                }
                .contentMargins(.bottom, 0, for: .scrollContent)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }

    private func step(_ symbol: String, _ by: Int) -> some View {
        Button {
            day = Calendar.current.date(byAdding: .day, value: by, to: day) ?? day
            Haptics.undo()
        } label: {
            Image(systemName: symbol).font(.system(size: 14, weight: .black))
                .foregroundStyle(Theme.ink).frame(width: 34, height: 34)
                .sticker(radius: 17, depth: 2)
        }
        .buttonStyle(StickerButtonStyle())
    }

    private var eraser: some View {
        let on = tool == .erase
        return Button { tool = .erase; Haptics.undo() } label: {
            Label("지우개", systemImage: "eraser.fill")
                .font(.jua(.subheadline))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .sticker(tint: on ? theme.accentColor.opacity(0.35) : nil, radius: 18, depth: on ? 0 : 3)
        }
        .buttonStyle(StickerButtonStyle())
        .padding(.bottom, 4)
    }

    private func chip(_ title: String, _ value: Tool, tint: Color?) -> some View {
        let on = tool == value
        return Button { tool = value; Haptics.undo() } label: {
            Text(on ? title : String(title.prefix(while: { $0 != " " })))
                .font(.jua(.subheadline))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, on ? 14 : 12).padding(.vertical, 8)
                .sticker(tint: on ? (tint ?? theme.accentColor.opacity(0.35)) : nil, radius: 18, depth: on ? 0 : 3)
        }
        .buttonStyle(StickerButtonStyle())
    }
}

private struct PlannerGrid: View {
    @Environment(\.appTheme) private var theme
    let day: Date
    let tool: PlannerView.Tool
    let labels: [PlannerLabel]

    @Environment(\.modelContext) private var context
    @Query private var slots: [PlannerSlot]
    @State private var lastCell: Int?
    @State private var eraseDrag = false
    @State private var box = ScrollBox()
    @State private var dragStart: CGFloat?

    private let labelW: CGFloat = 28, panelGap: CGFloat = 14, cellGap: CGFloat = 2
    private let rowH: CGFloat = 30, rowGap: CGFloat = 4
    private let edgeW: CGFloat = 28

    init(day: Date, tool: PlannerView.Tool, labels: [PlannerLabel]) {
        self.day = day
        self.tool = tool
        self.labels = labels
        _slots = Query(filter: #Predicate { $0.date == day })
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    summary
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 0) {
                            Spacer().frame(width: labelW)
                            Text("계획").frame(maxWidth: .infinity)
                            Spacer().frame(width: panelGap)
                            Text("실제").frame(maxWidth: .infinity)
                        }
                        .font(.jua(.caption))
                        .foregroundStyle(Theme.ink.opacity(0.7))

                        GeometryReader { g in grid(width: g.size.width) }
                            .frame(height: 24 * (rowH + rowGap))
                    }
                    .padding(14)
                    .sticker()
                }
                .padding(.horizontal, edgeW)
                .padding(.bottom, 24)
                .background(ScrollFinder(box: box))
            }
            // 칠하는 중엔 손가락이 칸을 칠해야 하므로 스크롤은 양쪽 가장자리가 대신한다
            .scrollDisabled(true)
            .overlay { HStack { edge; Spacer(); edge } }
            .task(id: day) {
                // 레이아웃이 잡힌 뒤에 아침 6시 줄로 이동
                try? await Task.sleep(for: .milliseconds(80))
                proxy.scrollTo(6, anchor: .top)
            }
        }
    }

    // MARK: grid

    private func grid(width: CGFloat) -> some View {
        let map = Dictionary(slots.map { ($0.layer * 1000 + $0.index, $0.category) }, uniquingKeysWith: { a, _ in a })
        let panelW = (width - labelW - panelGap) / 2
        let cellW = (panelW - 5 * cellGap) / 6
        return VStack(spacing: rowGap) {
            ForEach(0..<24, id: \.self) { hour in
                HStack(spacing: 0) {
                    Text(String(format: "%02d", hour))
                        .font(.jua(.caption2))
                        .foregroundStyle(Theme.ink.opacity(0.7))
                        .frame(width: labelW, alignment: .leading)
                    panel(hour: hour, layer: 0, map: map, cellW: cellW)
                    Spacer().frame(width: panelGap)
                    panel(hour: hour, layer: 1, map: map, cellW: cellW)
                }
                .frame(height: rowH)
                .id(hour)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { paint(at: $0.location, width: width) }
                .onEnded { _ in lastCell = nil })
    }

    private func panel(hour: Int, layer: Int, map: [Int: Int], cellW: CGFloat) -> some View {
        HStack(spacing: cellGap) {
            ForEach(0..<6, id: \.self) { col in
                let key = map[layer * 1000 + hour * 6 + col]
                // 라벨이 없는 칸(옛 데이터)은 회색
                let fill: Color? = key.map { k in labels.first { $0.key == k }?.color ?? .gray }
                RoundedRectangle(cornerRadius: 4)
                    .fill(fill ?? theme.paper)
                    .overlay { RoundedRectangle(cornerRadius: 4).stroke(Theme.ink.opacity(fill == nil ? 0.18 : 0.6), lineWidth: 1) }
                    .frame(width: cellW)
            }
        }
    }

    // MARK: edge scroll

    private var edge: some View {
        Color.clear.frame(width: edgeW).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .onChanged { v in
                    guard let sv = box.view else { return }
                    if dragStart == nil { dragStart = sv.contentOffset.y }
                    sv.contentOffset.y = clamp(sv, (dragStart ?? 0) - v.translation.height)
                }
                .onEnded { v in
                    guard let sv = box.view, let start = dragStart else { return }
                    let target = clamp(sv, start - v.predictedEndTranslation.height)
                    UIView.animate(withDuration: 0.5, delay: 0, options: [.curveEaseOut, .allowUserInteraction]) {
                        sv.contentOffset.y = target
                    }
                    dragStart = nil
                })
    }

    private func clamp(_ sv: UIScrollView, _ y: CGFloat) -> CGFloat {
        min(max(y, -sv.adjustedContentInset.top), max(-sv.adjustedContentInset.top, sv.contentSize.height - sv.bounds.height + sv.adjustedContentInset.bottom))
    }

    // MARK: painting

    /// 손가락 위치 → (layer, index). 라벨/패널 사이 여백이면 nil
    private func locate(_ p: CGPoint, width: CGFloat) -> (layer: Int, index: Int)? {
        let panelW = (width - labelW - panelGap) / 2
        let cellW = (panelW - 5 * cellGap) / 6
        let hour = Int(p.y / (rowH + rowGap))
        guard (0..<24).contains(hour), p.y >= 0 else { return nil }
        var x = p.x - labelW
        var layer = 0
        if x < 0 { return nil }
        if x >= panelW + panelGap { x -= panelW + panelGap; layer = 1 }
        else if x > panelW { return nil }
        let col = min(5, max(0, Int(x / (cellW + cellGap))))
        return (layer, hour * 6 + col)
    }

    private func paint(at point: CGPoint, width: CGFloat) {
        guard let cell = locate(point, width: width) else { return }
        let key = cell.layer * 1000 + cell.index
        guard key != lastCell else { return }
        let first = lastCell == nil
        lastCell = key

        let existing = slots.first { $0.layer == cell.layer && $0.index == cell.index }
        // 같은 색 칸을 다시 누르면 지우기 (드래그 중엔 처음 칸 기준으로 계속 지움)
        if first, case .paint(let k) = tool { eraseDrag = existing?.category == k }
        switch tool {
        case .erase:
            if let existing { context.delete(existing); Haptics.tick() }
        case .paint(let key):
            if eraseDrag {
                if let existing { context.delete(existing); Haptics.tick() }
                return
            }
            if let existing {
                guard existing.category != key else { return }
                existing.category = key
            } else {
                context.insert(PlannerSlot(date: day, index: cell.index, layer: cell.layer, category: key))
            }
            Haptics.tick()
        }
    }

    // MARK: summary

    private var summary: some View {
        let used = labels.filter { label in slots.contains { $0.category == label.key } }
        return VStack(alignment: .leading, spacing: 8) {
            if used.isEmpty {
                Text("위에서 칠하기 도구를 고르고 10분 칸을 칠해 보세요. 🎨 버튼으로 카테고리와 색을 바꿀 수 있어요.\n왼쪽은 계획, 오른쪽은 실제예요. 화면 양쪽 가장자리를 밀면 스크롤돼요.")
                    .font(.jua(.footnote))
                    .foregroundStyle(Theme.ink.opacity(0.75))
            } else {
                ForEach(used) { label in
                    HStack(spacing: 8) {
                        Circle().fill(label.color).frame(width: 12, height: 12).overlay { Circle().stroke(Theme.ink, lineWidth: 1.5) }
                        Text("\(label.emoji) \(label.name)").font(.jua(.subheadline))
                        Spacer()
                        Text("계획 \(minutes(label, layer: 0)) · 실제 \(minutes(label, layer: 1))")
                            .font(.jua(.caption))
                            .foregroundStyle(Theme.ink.opacity(0.75))
                    }
                    .foregroundStyle(Theme.ink)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .sticker(radius: 18, depth: 3)
    }

    private func minutes(_ label: PlannerLabel, layer: Int) -> String {
        let total = slots.filter { $0.category == label.key && $0.layer == layer }.count * 10
        if total == 0 { return "0분" }
        return total >= 60 ? "\(total / 60)시간" + (total % 60 > 0 ? " \(total % 60)분" : "") : "\(total)분"
    }
}

/// ScrollView 가 바탕으로 쓰는 UIScrollView 를 찾아 두는 상자 (가장자리 스크롤용)
private final class ScrollBox { var view: UIScrollView? }

private struct ScrollFinder: UIViewRepresentable {
    let box: ScrollBox
    func makeUIView(context: Context) -> UIView { UIView() }
    func updateUIView(_ v: UIView, context: Context) {
        DispatchQueue.main.async {
            var s = v.superview
            while let x = s, !(x is UIScrollView) { s = x.superview }
            box.view = s as? UIScrollView
        }
    }
}
