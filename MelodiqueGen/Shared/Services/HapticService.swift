import UIKit

// MARK: - HapticService

/// Provides streamlined haptic feedback using UIKit feedback generators.
///
/// All methods are `@MainActor` and static. Each call creates, prepares,
/// and fires a generator in a single pass to minimize perceived latency.
struct HapticService: Sendable {

    /// Triggers a light impact haptic — suitable for subtle UI interactions.
    @MainActor
    static func light() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }

    /// Triggers a medium impact haptic — suitable for standard interactions.
    @MainActor
    static func medium() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
    }

    /// Triggers a success notification haptic.
    @MainActor
    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
    }

    /// Triggers an error notification haptic.
    @MainActor
    static func error() {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
    }
}
