import UIKit

enum Haptics {
    static func done() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func tick() { UISelectionFeedbackGenerator().selectionChanged() }
    static func undo() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
}
