import Foundation
import WidgetKit

/// 앱이 쓰고 위젯이 읽는 "오늘 상태" 스냅샷. App Group 의 UserDefaults 로 공유한다.
struct WidgetSnapshot: Codable {
    static let groupID = "group.com.kimjuheon.routinize"
    private static let key = "widgetSnapshot"

    struct Item: Codable { var emoji: String; var name: String; var done: Bool }

    var day: Date
    /// green / yellow / red / rest / none
    var state: String
    var done: Int
    var total: Int
    // 아래는 나중에 추가한 필드라 옵셔널 (이전 버전이 저장한 스냅샷도 읽히게)
    var items: [Item]?
    var pro: Bool?
    var theme: String?

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: groupID)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.groupID)?.set(data, forKey: Self.key)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// 프로 구독·테마가 바뀌었을 때 나머지는 그대로 두고 이 둘만 갱신한다.
    static func updateAppearance(pro: Bool, theme: String) {
        guard var s = load(), s.pro != pro || s.theme != theme else { return }
        s.pro = pro
        s.theme = theme
        s.save()
    }
}
