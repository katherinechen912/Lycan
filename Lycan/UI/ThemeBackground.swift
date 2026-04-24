import SwiftUI

// MARK: - Theme Background
// Unified diffuse-glow background used throughout the app.

struct ThemeBackground: View {
    let theme: AppTheme

    private var palette: ThemePalette {
        ThemeSystem.palette(for: theme)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    palette.backgroundBase,
                    palette.backgroundSecondary,
                    palette.backgroundTertiary
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(palette.primary.opacity(0.16))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: -140, y: -220)

            Circle()
                .fill(palette.secondary.opacity(0.14))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: 140, y: -110)

            Circle()
                .fill(palette.accent.opacity(0.10))
                .frame(width: 290, height: 290)
                .blur(radius: 90)
                .offset(x: -20, y: 260)

            Rectangle()
                .fill(.black.opacity(0.16))
                .ignoresSafeArea()
        }
    }
}
