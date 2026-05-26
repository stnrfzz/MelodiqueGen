import SwiftUI

// MARK: - Typography Modifiers

/// Title typography — large, bold, rounded.
struct TitleTypography: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(.title, design: .rounded, weight: .bold))
            .foregroundStyle(AppTheme.textPrimary)
    }
}

/// Subtitle typography — secondary heading with semibold weight.
struct SubtitleTypography: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(.title3, design: .rounded, weight: .semibold))
            .foregroundStyle(AppTheme.textPrimary)
    }
}

/// Body typography — standard readable text.
struct BodyTypography: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(.body, design: .rounded, weight: .regular))
            .foregroundStyle(AppTheme.textSecondary)
    }
}

/// Caption typography — small supplementary text.
struct CaptionTypography: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(.caption, design: .rounded, weight: .medium))
            .foregroundStyle(AppTheme.textSecondary)
    }
}

/// Knob-label typography — monospaced numerals for knob and slider readouts.
struct KnobLabelTypography: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(.caption2, design: .monospaced, weight: .bold))
            .foregroundStyle(AppTheme.textPrimary)
    }
}

// MARK: - View Extensions

extension View {

    /// Applies title typography — large, bold, rounded.
    func titleStyle() -> some View {
        modifier(TitleTypography())
    }

    /// Applies subtitle typography — medium-weight secondary heading.
    func subtitleStyle() -> some View {
        modifier(SubtitleTypography())
    }

    /// Applies body typography — standard readable text.
    func bodyStyle() -> some View {
        modifier(BodyTypography())
    }

    /// Applies caption typography — small supplementary text.
    func captionStyle() -> some View {
        modifier(CaptionTypography())
    }

    /// Applies knob-label typography — monospaced values for controls.
    func knobLabelStyle() -> some View {
        modifier(KnobLabelTypography())
    }
}
