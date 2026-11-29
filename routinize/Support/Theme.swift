import SwiftUI
import UIKit

/// "스티커" 디자인 언어: 굵은 잉크색 외곽선 + 한쪽으로 밀린 단단한 그림자 + 말랑한 둥근 글꼴.
/// 라이트=크림 종이 위 갈색 잉크, 다크=짙은 종이 위 크림색 잉크.
enum Theme {
    static let ink = dynamic(light: (0.20, 0.14, 0.11, 1), dark: (0.96, 0.93, 0.88, 1))
    static let shadowInk = dynamic(light: (0.20, 0.14, 0.11, 1), dark: (0.96, 0.93, 0.88, 0.30))
    static let card = dynamic(light: (1.00, 0.99, 0.96, 1), dark: (0.19, 0.16, 0.14, 1))
    /// 프로가 아니면 항상 기본(크림) 테마. 테마가 바뀌면 RoutinizeApp 이 화면을 다시 그린다.
    static var current: AppTheme {
        guard UserDefaults.standard.bool(forKey: Pro.key) else { return .cream }
        return AppTheme(rawValue: UserDefaults.standard.string(forKey: AppTheme.key) ?? "") ?? .cream
    }

    private static func dynamic(light: (CGFloat, CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat, CGFloat)) -> Color {
        Color(uiColor: UIColor { trait in
            let c = trait.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
    }
}

extension EnvironmentValues {
    /// 현재 적용된 색상 테마. RoutinizeApp 이 넣어 주고, 바뀌면 이걸 읽는 화면만 다시 그려진다.
    @Entry var appTheme: AppTheme = .cream
}

/// 테마 종이색 배경 (`.background { PaperBackground() }`)
struct PaperBackground: View {
    @Environment(\.appTheme) private var theme
    var body: some View { theme.paper }
}

extension View {
    /// List / Form 에 붙이면 기본 회색 배경 대신 따뜻한 배경이 깔린다.
    func warmBackground() -> some View {
        scrollContentBackground(.hidden).background { PaperBackground() }
    }

    /// 외곽선 + 밀린 그림자가 있는 스티커 카드. `tint` 는 카드색 위에 얹는 색.
    func sticker(tint: Color? = nil, radius: CGFloat = 22, depth: CGFloat = 4) -> some View {
        background {
            ZStack {
                RoundedRectangle(cornerRadius: radius).fill(Theme.shadowInk).offset(x: depth, y: depth)
                RoundedRectangle(cornerRadius: radius).fill(Theme.card)
                if let tint { RoundedRectangle(cornerRadius: radius).fill(tint) }
            }
        }
        .overlay { RoundedRectangle(cornerRadius: radius).stroke(Theme.ink, lineWidth: 2) }
    }
}

/// 누르면 살짝 눌리는 스티커 버튼
struct StickerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(x: configuration.isPressed ? 2 : 0, y: configuration.isPressed ? 2 : 0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

struct SectionLabel: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.jua(.subheadline))
            .foregroundStyle(Theme.ink)
            .padding(.leading, 4)
    }
}

/// 체크 도장 (완료되면 초록으로 채워지며 통통 튄다)
struct CheckStamp: View {
    let isOn: Bool
    var size: CGFloat = 34

    var body: some View {
        ZStack {
            Circle().fill(isOn ? TrafficLight.green.color : .clear)
            Circle().stroke(Theme.ink, lineWidth: 2)
            if isOn {
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.45, weight: .black))
                    .foregroundStyle(.white)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
        .animation(.spring(duration: 0.35, bounce: 0.55), value: isOn)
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
