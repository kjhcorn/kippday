import SwiftUI
import UIKit

/// 프로 여부를 아는 앱 전용 부분. 색 팔레트는 Shared/Sticker.swift
extension Theme {
    /// 프로가 아니면 항상 기본(크림) 테마. 테마가 바뀌면 RoutinizeApp 이 화면을 다시 그린다.
    static var current: AppTheme {
        guard UserDefaults.standard.bool(forKey: Pro.key) else { return .cream }
        return AppTheme(rawValue: UserDefaults.standard.string(forKey: AppTheme.key) ?? "") ?? .cream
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
