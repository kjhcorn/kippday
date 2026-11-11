import Foundation
import SwiftData

@Model
final class ReflectionQuestion {
    var text: String = ""
    var sortOrder: Int = 0

    init(text: String, sortOrder: Int) {
        self.text = text
        self.sortOrder = sortOrder
    }
}

enum ReflectionDefaults {
    /// 질문 편집 화면을 처음 열 때 한 번만 목록으로 복사된다.
    static let questions = [
        "오늘 가장 잘한 일은?",
        "내일 하나만 바꾼다면?",
        "오늘 나를 웃게 한 순간은?",
        "오늘 고마웠던 일은?",
        "오늘 배운 것 하나는?",
        "지금 몸과 마음은 어때요?",
    ]
    static let seededKey = "questionsSeeded"
}
