import SwiftUI

// MARK: - NeonGlowModifier

/// A `ViewModifier` that applies a vibrant neon glow effect.
///
/// Creates a luminous halo by layering two colored shadows with
/// progressively increasing blur radius — a tight inner glow and a
/// wider, softer outer glow.
struct NeonGlowModifier: ViewModifier {

    /// The glow color.
    var color: Color = AppTheme.primary

    /// The base blur radius for the inner glow layer.
    var radius: CGFloat = 8

    /// The opacity multiplier (0–1) controlling overall glow brightness.
    var intensity: Double = 0.6

    func body(content: Content) -> some View {
        content
            // Inner glow — tight and bright.
            .shadow(color: color.opacity(intensity), radius: radius, x: 0, y: 0)
            // Outer glow — wider and softer for a richer bloom.
            .shadow(color: color.opacity(intensity * 0.5), radius: radius * 2, x: 0, y: 0)
    }
}
