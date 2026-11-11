import SwiftUI
import SwiftData
import UIKit

/// 10분 플래너의 칠해진 칸 하나. 하루 = 144칸 (index 0 = 00:00~00:10).
@Model
final class PlannerSlot {
    /// startOfDay 로 정규화된 날짜
    var date: Date = Date()
    /// 0...143
    var index: Int = 0
    /// 0 = 계획, 1 = 실제
    var layer: Int = 0
    /// PlannerLabel.key
    var category: Int = 0

    init(date: Date, index: Int, layer: Int, category: Int) {
        self.date = date
        self.index = index
        self.layer = layer
        self.category = category
    }
}

/// 플래너 카테고리 (이름·이모지·색을 직접 편집). 칸은 `PlannerSlot.category == key` 로 연결된다.
@Model
final class PlannerLabel {
    /// 칸이 참조하는 안정적인 번호. 한 번 정하면 바뀌지 않는다.
    var key: Int = 0
    var name: String = ""
    var emoji: String = "✨"
    var red: Double = 0.9
    var green: Double = 0.5
    var blue: Double = 0.3
    var sortOrder: Int = 0

    init(key: Int, name: String, emoji: String, rgb: (Double, Double, Double), sortOrder: Int) {
        self.key = key
        self.name = name
        self.emoji = emoji
        (red, green, blue) = rgb
        self.sortOrder = sortOrder
    }

    var color: Color { Color(red: red, green: green, blue: blue) }

    func setColor(_ color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        (red, green, blue) = (Double(r), Double(g), Double(b))
    }

    static let seededKey = "plannerSeeded"

    /// 처음 한 번만 기본 카테고리를 넣는다. 키 0~5 는 이전 버전에서 칠한 칸과 같은 번호.
    static func seedIfNeeded(in context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        // 앱이 바로 꺼져 플래그가 저장되지 못한 경우에도 중복으로 넣지 않는다
        guard ((try? context.fetchCount(FetchDescriptor<PlannerLabel>())) ?? 0) == 0 else { return }
        let defaults: [(String, String, (Double, Double, Double))] = [
            ("집중", "📚", (0.45, 0.62, 0.85)), ("운동", "🏃", (0.36, 0.72, 0.45)),
            ("식사", "🍚", (0.96, 0.76, 0.27)), ("휴식", "🛋️", (0.85, 0.58, 0.75)),
            ("이동", "🚌", (0.62, 0.62, 0.66)), ("기타", "✨", (0.91, 0.47, 0.29)),
        ]
        for (i, d) in defaults.enumerated() {
            context.insert(PlannerLabel(key: i, name: d.0, emoji: d.1, rgb: d.2, sortOrder: i))
        }
        // 저장이 끝난 뒤에만 "넣었음" 표시를 남긴다 (저장 전에 앱이 꺼져도 다음에 다시 채워짐)
        if (try? context.save()) != nil { UserDefaults.standard.set(true, forKey: seededKey) }
    }
}
