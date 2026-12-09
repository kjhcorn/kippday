import SwiftUI

/// 신호등 기준값 (설정에서 변경, UserDefaults 저장)
enum TrafficKey {
    static let green = "greenThreshold"
    static let yellow = "yellowThreshold"
    static let defaultGreen = 70
    static let defaultYellow = 30
}

enum TrafficLight: String, CaseIterable {
    case red, yellow, green, rest, vacation, none

    /// percent: 0...100
    static func from(done: Int, total: Int, isRest: Bool, green: Int, yellow: Int) -> TrafficLight {
        if isRest { return .rest }
        guard total > 0 else { return .none }
        let percent = done * 100 / total
        if percent >= green { return .green }
        if percent >= yellow { return .yellow }
        return .red
    }

    var color: Color {
        switch self {
        case .green: Color(red: 0.36, green: 0.72, blue: 0.45)
        case .yellow: Color(red: 0.96, green: 0.76, blue: 0.27)
        case .red: Color(red: 0.90, green: 0.45, blue: 0.40)
        case .rest, .vacation, .none: .gray
        }
    }

    var title: String {
        switch self {
        case .green: "잘하고 있어요"
        case .yellow: "절반의 걸음도 충분해요"
        case .red: "오늘은 천천히 가요"
        case .rest: "🌙 오늘은 휴식"
        case .vacation: "🏖️ 휴가 중이에요"
        case .none: "오늘은 비어 있어요"
        }
    }
}
