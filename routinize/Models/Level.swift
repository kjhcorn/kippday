import SwiftUI

/// 루틴 난이도. 어떤 단계든 완료로 인정된다.
enum Level: Int, Codable, CaseIterable, Identifiable {
    case light, basic, high

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .light: "가볍게"
        case .basic: "기본"
        case .high: "높게"
        }
    }

    var color: Color {
        switch self {
        case .light: Color(red: 0.60, green: 0.80, blue: 0.90)
        case .basic: Color(red: 0.45, green: 0.62, blue: 0.85)
        case .high: Color(red: 0.38, green: 0.40, blue: 0.75)
        }
    }
}
