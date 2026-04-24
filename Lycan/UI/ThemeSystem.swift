import SwiftUI

// MARK: - Theme Palette
// Shared palette used across the product shell and game views.

struct ThemePalette {
    let backgroundBase: Color
    let backgroundSecondary: Color
    let backgroundTertiary: Color

    let primary: Color
    let secondary: Color
    let accent: Color

    let textPrimary: Color
    let textSecondary: Color

    let panelFill: Color
    let panelStroke: Color

    let success: Color
    let danger: Color
}

// MARK: - Theme System
enum ThemeSystem {
    static func palette(for theme: AppTheme) -> ThemePalette {
        switch theme {
        case .crimson:
            return ThemePalette(
                backgroundBase: Color(red: 0.03, green: 0.02, blue: 0.06),
                backgroundSecondary: Color(red: 0.16, green: 0.03, blue: 0.08),
                backgroundTertiary: Color(red: 0.10, green: 0.02, blue: 0.12),
                primary: Color(red: 1.00, green: 0.27, blue: 0.33),
                secondary: Color(red: 0.67, green: 0.08, blue: 0.18),
                accent: Color(red: 1.00, green: 0.48, blue: 0.55),
                textPrimary: .white,
                textSecondary: Color.white.opacity(0.72),
                panelFill: Color.white.opacity(0.08),
                panelStroke: Color(red: 1.00, green: 0.27, blue: 0.33).opacity(0.22),
                success: Color(red: 0.23, green: 0.83, blue: 0.45),
                danger: Color(red: 1.00, green: 0.27, blue: 0.33)
            )

        case .cyan:
            return ThemePalette(
                backgroundBase: Color(red: 0.02, green: 0.03, blue: 0.08),
                backgroundSecondary: Color(red: 0.02, green: 0.12, blue: 0.14),
                backgroundTertiary: Color(red: 0.01, green: 0.06, blue: 0.12),
                primary: Color(red: 0.14, green: 0.80, blue: 0.92),
                secondary: Color(red: 0.05, green: 0.48, blue: 0.62),
                accent: Color(red: 0.39, green: 0.96, blue: 1.00),
                textPrimary: .white,
                textSecondary: Color.white.opacity(0.72),
                panelFill: Color.white.opacity(0.08),
                panelStroke: Color(red: 0.14, green: 0.80, blue: 0.92).opacity(0.22),
                success: Color(red: 0.23, green: 0.83, blue: 0.45),
                danger: Color(red: 1.00, green: 0.30, blue: 0.36)
            )

        case .violet:
            return ThemePalette(
                backgroundBase: Color(red: 0.03, green: 0.02, blue: 0.08),
                backgroundSecondary: Color(red: 0.11, green: 0.04, blue: 0.18),
                backgroundTertiary: Color(red: 0.06, green: 0.02, blue: 0.13),
                primary: Color(red: 0.69, green: 0.36, blue: 1.00),
                secondary: Color(red: 0.37, green: 0.18, blue: 0.82),
                accent: Color(red: 0.87, green: 0.72, blue: 1.00),
                textPrimary: .white,
                textSecondary: Color.white.opacity(0.72),
                panelFill: Color.white.opacity(0.08),
                panelStroke: Color(red: 0.69, green: 0.36, blue: 1.00).opacity(0.22),
                success: Color(red: 0.23, green: 0.83, blue: 0.45),
                danger: Color(red: 1.00, green: 0.30, blue: 0.36)
            )

        case .gold:
            return ThemePalette(
                backgroundBase: Color(red: 0.04, green: 0.03, blue: 0.02),
                backgroundSecondary: Color(red: 0.18, green: 0.11, blue: 0.02),
                backgroundTertiary: Color(red: 0.10, green: 0.07, blue: 0.02),
                primary: Color(red: 1.00, green: 0.79, blue: 0.29),
                secondary: Color(red: 0.77, green: 0.53, blue: 0.12),
                accent: Color(red: 1.00, green: 0.90, blue: 0.57),
                textPrimary: .white,
                textSecondary: Color.white.opacity(0.74),
                panelFill: Color.white.opacity(0.08),
                panelStroke: Color(red: 1.00, green: 0.79, blue: 0.29).opacity(0.22),
                success: Color(red: 0.30, green: 0.82, blue: 0.48),
                danger: Color(red: 1.00, green: 0.33, blue: 0.38)
            )
        }
    }
}
