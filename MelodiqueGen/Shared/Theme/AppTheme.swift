import SwiftUI

// MARK: - AppTheme

/// Centralized design system for MelodiqueGen.
///
/// Provides color, spacing, and corner-radius tokens for a dark, modern,
/// glassmorphism + neon aesthetic. All values are static constants so they
/// can be referenced from any thread without synchronization.
struct AppTheme: Sendable {

    // MARK: - Colors

    /// Dark gradient background — near-black (#0A0A0F) to deep navy (#1A1A2E).
    static let backgroundGradient = LinearGradient(
        colors: [Color(hex: "0A0A0F"), Color(hex: "1A1A2E")],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Surface color for glassmorphism cards — deep indigo at 80 % opacity.
    static let surface = Color(hex: "16162A").opacity(0.8)

    /// Vibrant cyan primary accent.
    static let primary = Color(hex: "00D4FF")

    /// Bold magenta secondary accent.
    static let secondary = Color(hex: "FF006E")

    /// Rich violet tertiary accent.
    static let accent = Color(hex: "8338EC")

    /// Bright green for success states.
    static let success = Color(hex: "00E676")

    /// High-contrast white for primary text (90 % opacity).
    static let textPrimary = Color.white.opacity(0.9)

    /// Subdued white for secondary text (60 % opacity).
    static let textSecondary = Color.white.opacity(0.6)

    /// Twelve vibrant, distinct colors — one per chromatic pitch class (C → B).
    ///
    /// Chosen for high contrast against dark backgrounds and perceptual
    /// distinctness from one another.
    static let noteColors: [Color] = [
        Color(hex: "FF3B30"),  // C  — Red
        Color(hex: "FF6B2C"),  // C♯ — Orange-Red
        Color(hex: "FF9500"),  // D  — Orange
        Color(hex: "FFCC00"),  // D♯ — Gold
        Color(hex: "34C759"),  // E  — Green
        Color(hex: "30D158"),  // F  — Emerald
        Color(hex: "00C7BE"),  // F♯ — Teal
        Color(hex: "00D4FF"),  // G  — Cyan
        Color(hex: "5AC8FA"),  // G♯ — Sky Blue
        Color(hex: "007AFF"),  // A  — Blue
        Color(hex: "AF52DE"),  // A♯ — Purple
        Color(hex: "FF2D55"),  // B  — Pink
    ]

    // MARK: - Spacing

    /// Spacing tokens for consistent layout rhythm.
    enum Spacing {
        /// 4 pt — extra-small spacing for tight elements.
        static let xs: CGFloat = 4
        /// 8 pt — small spacing for related elements.
        static let sm: CGFloat = 8
        /// 16 pt — medium spacing for standard gaps.
        static let md: CGFloat = 16
        /// 24 pt — large spacing for section separation.
        static let lg: CGFloat = 24
        /// 32 pt — extra-large spacing for major sections.
        static let xl: CGFloat = 32
    }

    // MARK: - Corner Radius

    /// Corner-radius tokens for consistent rounded shapes.
    enum CornerRadius {
        /// 8 pt — subtle rounding for small elements.
        static let sm: CGFloat = 8
        /// 12 pt — moderate rounding for cards and buttons.
        static let md: CGFloat = 12
        /// 16 pt — prominent rounding for panels.
        static let lg: CGFloat = 16
        /// 24 pt — pill-shaped rounding for large containers.
        static let xl: CGFloat = 24
    }
}
