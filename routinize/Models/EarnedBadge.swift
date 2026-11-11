import Foundation
import SwiftData

/// 한 번 받은 배지는 데이터를 고쳐도 유지된다.
@Model
final class EarnedBadge {
    @Attribute(.unique) var id: String = ""
    var earnedAt: Date = Date()

    init(id: String, earnedAt: Date = Date()) {
        self.id = id
        self.earnedAt = earnedAt
    }
}
