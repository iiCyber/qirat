import UIKit

@MainActor
enum Haptics {
    private static let key = UIImpactFeedbackGenerator(style: .light)
    private static let action = UIImpactFeedbackGenerator(style: .medium)
    private static let change = UISelectionFeedbackGenerator()
    private static let result = UINotificationFeedbackGenerator()

    static func prepare() {
        key.prepare()
        change.prepare()
    }

    static func tap() {
        key.impactOccurred(intensity: 0.7)
        key.prepare()
    }

    static func impact() { action.impactOccurred() }
    static func selection() { change.selectionChanged() }
    static func success() { result.notificationOccurred(.success) }
    static func warning() { result.notificationOccurred(.warning) }
}
