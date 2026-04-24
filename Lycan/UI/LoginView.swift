import SwiftUI

// MARK: - Login View
// This version removes the large top logo and the email input field.
// It keeps the product feeling cleaner and more compact.

struct LoginView: View {
    @Bindable var appState: AppState

    @AppStorage("playerName") private var storedPlayerName: String = ""

    @State private var inputName: String = ""
    @State private var showDemoAlert = false
    @State private var demoMessage = ""

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ThemeBackground(theme: appState.theme)

                VStack(spacing: geometry.size.height * 0.024) {
                    Spacer(minLength: 36)

                    VStack(spacing: 10) {
                        Text("LYCAN")
                            .font(.system(size: 40, weight: .black, design: .serif))
                            .foregroundColor(.white)
                            .tracking(4)

                        Text(
                            appState.localized(
                                "A judge, god-mode and private-role assistant.",
                                "一个法官、上帝与私密身份辅助助手。"
                            )
                        )
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white.opacity(0.68))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                    }

                    VStack(spacing: 16) {
                        formField(
                            title: appState.localized("Display Name", "昵称"),
                            placeholder: appState.localized("Enter your nickname", "输入你的昵称"),
                            text: $inputName
                        )

                        Button(action: enterAppLocally) {
                            primaryButton(appState.localized("ENTER APP", "进入应用"))
                        }
                        .disabled(inputName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .opacity(inputName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1.0)
                    }
                    .padding(22)
                    .background(cardBackground)
                    .padding(.horizontal, 20)

                    authDivider

                    VStack(spacing: 14) {
                        authButton(
                            icon: "applelogo",
                            title: "Sign in with Apple",
                            fill: .white,
                            textColor: .black
                        ) {
                            demoMessage = appState.localized(
                                "Apple sign-in can remain a presentation layer if full backend authentication is outside the current scope.",
                                "如果完整后端认证暂时不在当前范围内，Apple 登录可以先作为展示层。"
                            )
                            showDemoAlert = true
                        }

                        authButton(
                            icon: "envelope.fill",
                            title: appState.localized("Email Sign-In", "邮箱登录"),
                            fill: Color.white.opacity(0.08),
                            textColor: .white
                        ) {
                            demoMessage = appState.localized(
                                "This build currently uses local profile storage instead of full email authentication.",
                                "当前版本先使用本地资料存储，而不是完整邮箱认证。"
                            )
                            showDemoAlert = true
                        }

                        authButton(
                            icon: "g.circle.fill",
                            title: "Google Sign-In",
                            fill: Color.white.opacity(0.08),
                            textColor: .white
                        ) {
                            demoMessage = appState.localized(
                                "Google sign-in is shown here as a complete product placeholder.",
                                "Google 登录在这里作为完整产品结构的展示占位。"
                            )
                            showDemoAlert = true
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer(minLength: 20)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            inputName = storedPlayerName
        }
        .alert(appState.localized("Demo Only", "仅演示"), isPresented: $showDemoAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(demoMessage)
        }
    }

    // MARK: - UI Components

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 28)
            .fill(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 28)
                    .stroke(palette.panelStroke, lineWidth: 1)
            )
    }

    private func formField(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.70))

            TextField(placeholder, text: text)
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
                .font(.system(size: 16, weight: .medium))
        }
    }

    private var authDivider: some View {
        HStack(spacing: 14) {
            Rectangle()
                .frame(height: 1)
                .foregroundColor(.white.opacity(0.08))

            Text(appState.localized("SIGN-IN OPTIONS", "登录选项"))
                .font(.system(size: 10, weight: .black, design: .monospaced))
                .foregroundColor(.white.opacity(0.50))
                .tracking(1.5)
                .fixedSize()

            Rectangle()
                .frame(height: 1)
                .foregroundColor(.white.opacity(0.08))
        }
        .padding(.horizontal, 20)
    }

    private func primaryButton(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 18, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(
                    colors: [palette.primary, palette.secondary],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(20)
            .shadow(color: palette.primary.opacity(0.26), radius: 16, y: 8)
    }

    private func authButton(
        icon: String,
        title: String,
        fill: Color,
        textColor: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))

                Text(title)
                    .font(.system(size: 16, weight: .semibold))

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .opacity(0.65)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .background(fill)
            .foregroundColor(textColor)
            .cornerRadius(20)
        }
    }

    // MARK: - Actions

    private func enterAppLocally() {
        let trimmedName = inputName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmedName.isEmpty ? "Guest" : trimmedName

        storedPlayerName = finalName
        appState.userName = finalName
        appState.userEmail = ""

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        withAnimation(.spring(response: 0.45, dampingFraction: 0.82)) {
            appState.isLoggedIn = true
        }
    }
}
