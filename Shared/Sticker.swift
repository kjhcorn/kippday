import SwiftUI
import UIKit

/// "스티커" 디자인 언어: 굵은 잉크색 외곽선 + 한쪽으로 밀린 단단한 그림자 + 말랑한 둥근 글꼴. 앱과 위젯이 같이 쓴다.
/// 라이트=크림 종이 위 갈색 잉크, 다크=짙은 종이 위 크림색 잉크.
enum Theme {
    static let ink = dynamic(light: (0.20, 0.14, 0.11, 1), dark: (0.96, 0.93, 0.88, 1))
    static let shadowInk = dynamic(light: (0.20, 0.14, 0.11, 1), dark: (0.96, 0.93, 0.88, 0.30))
    static let card = dynamic(light: (1.00, 0.99, 0.96, 1), dark: (0.19, 0.16, 0.14, 1))
    private static func dynamic(light: (CGFloat, CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat, CGFloat)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }
}

/// 앱 전체 글꼴: Jua(주아체, SIL OFL). Fonts/Jua-Regular.ttf 를 앱 시작 때 등록한다.
/// 주아에 없는 글자(예: "·")는 시스템 글꼴로 자동 대체된다.
extension Font {
    static let juaName = "Jua"

    /// 텍스트 스타일에 맞춰 크기가 조절되는(Dynamic Type) 주아
    static func jua(_ style: Font.TextStyle = .body) -> Font {
        let base: CGFloat
        switch style {
        case .largeTitle: base = 34
        case .title: base = 28
        case .title2: base = 22
        case .title3: base = 20
        case .headline, .body: base = 17
        case .callout: base = 16
        case .subheadline: base = 15
        case .footnote: base = 13
        case .caption: base = 12
        case .caption2: base = 11
        @unknown default: base = 17
        }
        return .custom(juaName, size: base, relativeTo: style)
    }

    /// 크기가 고정된 주아 (큰 제목, 이모지 칸 등)
    static func jua(size: CGFloat) -> Font { .custom(juaName, fixedSize: size) }
}
