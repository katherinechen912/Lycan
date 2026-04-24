import SwiftUI

// MARK: - Dossier View
// Player-facing profile and settings hub.
// This version is aligned with the built-in avatar ProfileView
// and does not use system photo picking.

struct DossierView: View {
    @Bindable var engine: GameEngine
    @Bindable var appState: AppState

    @AppStorage("lycan_games_played") private var gamesPlayed: Int = 0
    @AppStorage("lycan_good_wins") private var goodWins: Int = 0
    @AppStorage("lycan_wolf_wins") private var wolfWins: Int = 0

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    private var winRateText: String {
        let totalWins = goodWins + wolfWins
        guard gamesPlayed > 0, totalWins > 0 else {
            return appState.localized("No data yet", "暂无数据")
        }

        let rate = Double(totalWins) / Double(max(gamesPlayed, 1)) * 100.0
        return String(format: "%.0f%%", rate)
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    pageHeader

                    ProfileView(appState: appState)

                    appearanceCard
                    languageAndVoiceCard
                    statsCard
                    productVisionCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 28)
            }
        }
        .navigationTitle("")
        .navigationBarHidden(true)
    }

    // MARK: - Header

    private var pageHeader: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 6) {
                Text(appState.localized("DOSSIER", "档案"))
                    .font(.system(size: 28, weight: .black, design: .serif))
                    .foregroundColor(.white)
                    .tracking(2)

                Text(appState.localized(
                    "Profile, preferences and local identity settings.",
                    "个人资料、偏好与本地身份设置。"
                ))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.66))
            }

            Spacer()

            ZStack {
                Circle()
                    .fill(palette.primary.opacity(0.18))
                    .frame(width: 50, height: 50)
                    .blur(radius: 8)

                Image(systemName: "person.text.rectangle.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(palette.primary)
            }
        }
    }

    // MARK: - Appearance

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Appearance", "外观"),
                subtitle: appState.localized("Select a visual atmosphere for the app.", "选择应用的整体视觉氛围。")
            )

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                themeOption(theme: .crimson, title: appState.localized("Crimson", "黑红"))
                themeOption(theme: .cyan, title: appState.localized("Cyan", "黑青"))
                themeOption(theme: .violet, title: appState.localized("Violet", "黑紫"))
                themeOption(theme: .gold, title: appState.localized("Gold", "黑金"))
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func themeOption(theme: AppTheme, title: String) -> some View {
        let optionPalette = ThemeSystem.palette(for: theme)
        let isActive = appState.theme == theme

        return Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                appState.theme = theme
            }
        }) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color.white.opacity(0.05))
                        .frame(height: 76)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(isActive ? optionPalette.primary.opacity(0.55) : Color.white.opacity(0.08), lineWidth: 1)
                        )

                    ZStack {
                        Circle()
                            .fill(optionPalette.primary.opacity(0.22))
                            .frame(width: 58, height: 58)
                            .blur(radius: 10)
                            .offset(x: -14, y: -6)

                        Circle()
                            .fill(optionPalette.secondary.opacity(0.18))
                            .frame(width: 50, height: 50)
                            .blur(radius: 10)
                            .offset(x: 18, y: 10)
                    }
                }

                HStack {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)

                    Spacer()

                    if isActive {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(optionPalette.primary)
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Language & Voice

    private var languageAndVoiceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Language & Voice", "语言与语音"),
                subtitle: appState.localized("Control text language and judge narration.", "控制文字语言与法官播报。")
            )

            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    languageButton(.english, title: "English")
                    languageButton(.chinese, title: "中文")
                }

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(appState.localized("Automatic Judge Voice", "自动法官语音"))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)

                        Text(appState.localized(
                            "Enable system voice narration during splash and gameplay.",
                            "在开屏与游戏流程中启用系统语音播报。"
                        ))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.60))
                    }

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { appState.isVoiceEnabled },
                        set: { newValue in
                            appState.isVoiceEnabled = newValue
                            JudgeSpeechManager.shared.isEnabled = newValue
                            if !newValue {
                                JudgeSpeechManager.shared.stopSpeaking()
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(palette.primary)
                }
                .padding(14)
                .background(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
                .cornerRadius(16)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func languageButton(_ language: AppLanguage, title: String) -> some View {
        let isActive = appState.language == language

        return Button(action: {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                appState.language = language
            }
        }) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(isActive ? palette.primary.opacity(0.82) : Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(isActive ? palette.primary.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                )
                .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stats

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Session Stats", "本地战绩"),
                subtitle: appState.localized("Lightweight local-only record keeping for presentation and future expansion.", "用于展示与后续扩展的轻量级本地战绩记录。")
            )

            HStack(spacing: 12) {
                statTile(
                    title: appState.localized("Games", "对局"),
                    value: "\(gamesPlayed)",
                    accent: palette.primary
                )

                statTile(
                    title: appState.localized("Good Wins", "好人胜"),
                    value: "\(goodWins)",
                    accent: palette.success
                )

                statTile(
                    title: appState.localized("Wolf Wins", "狼人胜"),
                    value: "\(wolfWins)",
                    accent: palette.danger
                )
            }

            statTile(
                title: appState.localized("Overall Win Rate", "总胜率"),
                value: winRateText,
                accent: palette.accent
            )
        }
        .padding(18)
        .background(cardBackground)
    }

    private func statTile(title: String, value: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.56))
                .tracking(1.2)

            Text(value)
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundColor(.white)

            RoundedRectangle(cornerRadius: 999)
                .fill(accent.opacity(0.9))
                .frame(width: 48, height: 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .cornerRadius(16)
    }

    // MARK: - Product Vision

    private var productVisionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Product Roadmap Surface", "产品路线展示"),
                subtitle: appState.localized("These cards visually communicate the intended completeness of the final app.", "这些卡片用于展示最终产品的完整性方向。")
            )

            visionRow(
                icon: "waveform.path.ecg.rectangle.fill",
                title: appState.localized("Voice Interaction", "语音交互"),
                body: appState.localized(
                    "Automatic judge narration, ritual voice cues and multimodal dramatic transitions.",
                    "自动法官播报、仪式化语音提示与多模态戏剧性过渡。"
                )
            )

            visionRow(
                icon: "person.crop.circle.badge.checkmark",
                title: appState.localized("Profile & Identity", "个人资料与身份"),
                body: appState.localized(
                    "Built-in avatar selection, local display identity and future account integration paths.",
                    "内置头像选择、本地昵称身份，以及未来账号接入路径。"
                )
            )

            visionRow(
                icon: "chart.xyaxis.line",
                title: appState.localized("Match Analytics", "对局统计"),
                body: appState.localized(
                    "Light local performance stats now, deeper structured match history later.",
                    "当前先做轻量本地战绩，后续可扩展为结构化对局历史。"
                )
            )
        }
        .padding(18)
        .background(cardBackground)
    }

    private func visionRow(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 42, height: 42)

                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(palette.primary)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)

                Text(body)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Shared UI

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(palette.primary)
                .tracking(2)

            Text(subtitle)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.58))
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(palette.panelStroke, lineWidth: 1)
            )
    }
}
