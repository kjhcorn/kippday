import Foundation
import WidgetKit

/// 앱이 쓰고 위젯이 읽는 "오늘 상태" 스냅샷. App Group 의 UserDefaults 로 공유한다.
struct WidgetSnapshot: Codable {
    static let groupID = "group.com.kimjuheon.routinize"
    private static let key = "widgetSnapshot"

    var day: Date
    /// green / yellow / red / rest / none
    var state: String
    var done: Int
    var total: Int

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: groupID)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.groupID)?.set(data, forKey: Self.key)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
