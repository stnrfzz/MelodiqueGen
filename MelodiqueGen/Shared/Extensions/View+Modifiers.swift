import SwiftUI

// MARK: - View + Design System Modifiers

extension View {

    /// Applies a frosted-glass card effect with configurable corner radius.
    ///
    /// Combines `ultraThinMaterial`, a subtle gradient border, rounded corners,
    /// and a soft drop shadow to create a glassmorphism aesthetic.
    ///
    /// - Parameter cornerRadius: The corner radius for the card shape.
    ///   Defaults to `AppTheme.CornerRadius.lg`.
    /// - Returns: A view with the glass-card modifier applied.
    func glassCard(cornerRadius: CGFloat = AppTheme.CornerRadius.lg) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }

    /// Applies a neon glow effect with layered colored shadows.
    ///
    /// Creates a vibrant glow by stacking two shadow layers with increasing
    /// blur radius for a rich, luminous appearance.
    ///
    /// - Parameters:
    ///   - color: The glow color. Defaults to `AppTheme.primary`.
    ///   - radius: The base blur radius. Defaults to `8`.
    ///   - intensity: The opacity multiplier for the glow (0–1). Defaults to `0.6`.
    /// - Returns: A view with the neon-glow modifier applied.
    func neonGlow(
        color: Color = AppTheme.primary,
        radius: CGFloat = 8,
        intensity: Double = 0.6
    ) -> some View {
        modifier(NeonGlowModifier(color: color, radius: radius, intensity: intensity))
    }
}
