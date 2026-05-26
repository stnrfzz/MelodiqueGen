import SwiftUI

// MARK: - Color + Hex Initializer

extension Color {

    /// Creates a `Color` from a hexadecimal string.
    ///
    /// Supports 6-character (`"FF0000"`) and 8-character (`"FF0000FF"`) hex
    /// strings. A leading `#` is stripped automatically if present.
    ///
    /// - Parameter hex: A hex color string (e.g., `"00D4FF"` or `"#00D4FF"`).
    init(hex: String) {
        let sanitized = hex
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "#", with: "")

        var rgbValue: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&rgbValue)

        let red, green, blue, alpha: Double

        switch sanitized.count {
        case 6:
            red   = Double((rgbValue >> 16) & 0xFF) / 255.0
            green = Double((rgbValue >> 8)  & 0xFF) / 255.0
            blue  = Double(rgbValue         & 0xFF) / 255.0
            alpha = 1.0
        case 8:
            red   = Double((rgbValue >> 24) & 0xFF) / 255.0
            green = Double((rgbValue >> 16) & 0xFF) / 255.0
            blue  = Double((rgbValue >> 8)  & 0xFF) / 255.0
            alpha = Double(rgbValue         & 0xFF) / 255.0
        default:
            red = 0; green = 0; blue = 0; alpha = 1.0
        }

        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

// MARK: - Theme Convenience Properties

extension Color {

    /// Vibrant cyan primary accent.
    static let themePrimary = AppTheme.primary

    /// Bold magenta secondary accent.
    static let themeSecondary = AppTheme.secondary

    /// Rich violet tertiary accent.
    static let themeAccent = AppTheme.accent

    /// Bright green for success states.
    static let themeSuccess = AppTheme.success

    /// High-contrast primary text.
    static let themeTextPrimary = AppTheme.textPrimary

    /// Subdued secondary text.
    static let themeTextSecondary = AppTheme.textSecondary
}
