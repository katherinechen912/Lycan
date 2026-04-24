import SwiftUI

// MARK: - Profile View
// Simplified profile card:
// - one fixed built-in avatar
// - editable display name
// - no avatar library
// - no photo picker

struct ProfileView: View {
    @Bindable var appState: AppState

    @AppStorage("lycan_profile_name") private var storedProfileName: String = ""

    @State private var draftName: String = ""

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    var body: some View {
        VStack(spacing: 18) {
            HStack(spacing: 14) {
                avatarSection

                VStack(alignment: .leading, spacing: 6) {
                    Text(appState.localized("Identity", "身份"))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(palette.primary)
                        .tracking(2)

                    Text(currentDisplayName)
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundColor(.white)

                    Text(appState.localized(
                        "Set a local display name for your in-app identity.",
                        "设置你的应用内本地昵称。"
                    ))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.62))
                }

                Spacer()
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(appState.localized("Display Name", "昵称"))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white.opacity(0.72))

                TextField(
                    appState.localized("Enter your nickname", "输入你的昵称"),
                    text: $draftName
                )
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(palette.panelStroke, lineWidth: 1)
                )
                .cornerRadius(18)
                .foregroundColor(.white)
            }

            HStack(spacing: 12) {
                Button(action: saveProfile) {
                    Text(appState.localized("SAVE PROFILE", "保存资料"))
                        .font(.system(size: 15, weight: .black))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(
                                colors: [palette.primary, palette.secondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .cornerRadius(16)
                }

                Button(action: resetProfile) {
                    Text(appState.localized("RESET", "重置"))
                        .font(.system(size: 15, weight: .black))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.white.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )
                        .cornerRadius(16)
                }
            }
        }
        .padding(18)
        .background(cardBackground)
        .onAppear {
            draftName = currentDisplayName
        }
    }

    // MARK: - Avatar

    private var avatarSection: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 92, height: 92)
                    .overlay(
                        Circle()
                            .stroke(palette.panelStroke, lineWidth: 1)
                    )

                ZStack {
                    LinearGradient(
                        colors: [palette.primary.opacity(0.85), palette.secondary.opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 42, weight: .bold))
                        .foregroundColor(.white.opacity(0.95))
                }
                .frame(width: 92, height: 92)
                .clipShape(Circle())
            }

            Text(appState.localized("Default Avatar", "默认头像"))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white.opacity(0.64))
        }
    }

    // MARK: - Shared UI

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(palette.panelStroke, lineWidth: 1)
            )
    }

    private var currentDisplayName: String {
        let fallback = appState.userName.isEmpty ? "Player" : appState.userName
        return storedProfileName.isEmpty ? fallback : storedProfileName
    }

    // MARK: - Actions

    private func saveProfile() {
        let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "Player" : trimmed

        storedProfileName = finalName
        appState.userName = finalName

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    private func resetProfile() {
        storedProfileName = ""
        draftName = appState.userName.isEmpty ? "Player" : appState.userName

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }
}
