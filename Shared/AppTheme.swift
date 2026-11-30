import SwiftUI
import UIKit

/// 프로 색상 테마. 종이(배경) 색과 강조색만 바뀌고 잉크·카드색은 그대로다. 앱과 위젯이 같이 쓴다.
enum AppTheme: String, CaseIterable, Identifiable {
    case cream, mint, lavender, sky, blush

    static let key = "appTheme"
    var id: String { rawValue }

    var title: String {
        switch self {
        case .cream: "크림"
        case .mint: "민트"
        case .lavender: "라벤더"
        case .sky: "하늘"
        case .blush: "블러시"
        }
    }

    /// 대체 앱 아이콘 이름. 크림은 기본 아이콘(nil).
    var iconName: String? { self == .cream ? nil : "AppIcon-\(rawValue.capitalized)" }

    private typealias RGB = (Double, Double, Double)

    private var paperRGB: (light: RGB, dark: RGB) {
        switch self {
        case .cream: ((0.992, 0.961, 0.925), (0.105, 0.090, 0.080))
        case .mint: ((0.929, 0.980, 0.949), (0.075, 0.110, 0.095))
        case .lavender: ((0.950, 0.941, 0.988), (0.100, 0.090, 0.130))
        case .sky: ((0.929, 0.961, 0.992), (0.080, 0.100, 0.130))
        case .blush: ((0.992, 0.941, 0.945), (0.130, 0.090, 0.100))
        }
    }

    /// nil = 기본 AccentColor
    var accent: Color? {
        switch self {
        case .cream: nil
        case .mint: Color(red: 0.20, green: 0.62, blue: 0.50)
        case .lavender: Color(red: 0.52, green: 0.44, blue: 0.80)
        case .sky: Color(red: 0.25, green: 0.52, blue: 0.85)
        case .blush: Color(red: 0.85, green: 0.38, blue: 0.52)
        }
    }

    /// `.tint()` 는 `Color.accentColor` 에 적용되지 않아서, 강조색을 직접 칠하는 곳은 이걸 쓴다.
    var accentColor: Color { accent ?? .accentColor }

    var paper: Color {
        let p = paperRGB
        return Color(uiColor: UIColor { t in
            let c = t.userInterfaceStyle == .dark ? p.dark : p.light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}
