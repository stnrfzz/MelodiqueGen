import SwiftUI

// MARK: - GlassCardModifier

/// A `ViewModifier` that applies a frosted-glass (glassmorphism) card effect.
///
/// Combines an `ultraThinMaterial` background, a subtle gradient border
/// (white 15 % → 5 % opacity), rounded corners, and a soft drop shadow.
struct GlassCardModifier: ViewModifier {

    /// The corner radius for the card shape.
    var cornerRadius: CGFloat = AppTheme.CornerRadius.lg

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.15),
                                Color.white.opacity(0.05),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(color: .black.opacity(0.3), radius: 10, x: 0, y: 5)
    }
}
