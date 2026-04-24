import SwiftUI

// MARK: - Join Room View
// This screen is used by player devices that want to join an existing room.

struct ContentView: View {
    @Bindable var engine: GameEngine

    @State private var inputCode: String = ""
    @State private var isSearching = false

    private var currentTheme: AppTheme {
        AppTheme(rawValue: UserDefaults.standard.string(forKey: "lycan_app_theme") ?? "") ?? .crimson
    }

    private var currentLanguage: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: "lycan_app_language") ?? "") ?? .english
    }

    private var palette: ThemePalette {
        ThemeSystem.palette(for: currentTheme)
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: currentTheme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 26) {
                    Spacer(minLength: 30)

                    headerSection
                    codeEntryCard
                    helperCard

                    Spacer(minLength: 60)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 28)
            }
        }
        .navigationBarHidden(true)
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(palette.primary.opacity(0.18))
                    .frame(width: 96, height: 96)
                    .blur(radius: 14)

                RoundedRectangle(cornerRadius: 26)
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 86, height: 86)
                    .overlay(
                        RoundedRectangle(cornerRadius: 26)
                            .stroke(palette.panelStroke, lineWidth: 1)
                    )

                Image(systemName: "person.2.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(palette.primary)
            }

            VStack(spacing: 8) {
                Text(localized("JOIN ROOM", "加入房间"))
                    .font(.system(size: 30, weight: .black, design: .serif))
                    .foregroundColor(.white)
                    .tracking(1.5)

                Text(
                    localized(
                        "Enter a 4-digit room code to join a nearby local session.",
                        "输入 4 位房间码，加入附近的本地游戏会话。"
                    )
                )
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.66))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 22)
            }
        }
    }

    // MARK: - Code Entry

    private var codeEntryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                localized("Room Code", "房间码"),
                subtitle: localized(
                    "Use the code shown on the host device.",
                    "使用房主设备上显示的房间码。"
                )
            )

            TextField("0000", text: $inputCode)
                .font(.system(size: 42, weight: .black, design: .monospaced))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                .padding(.vertical, 18)
                .padding(.horizontal, 14)
                .background(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(inputCode.isEmpty ? Color.white.opacity(0.08) : palette.primary.opacity(0.45), lineWidth: 1.1)
                )
                .cornerRadius(18)

            Button(action: joinRoom) {
                Text(isSearching ? localized("SEARCHING...", "搜索中...") : localized("JOIN THE DEN", "进入房间"))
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
                    .shadow(color: palette.primary.opacity(0.28), radius: 16, y: 8)
            }
            .disabled(inputCode.count != 4)
            .opacity(inputCode.count == 4 ? 1.0 : 0.55)
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - Helper

    private var helperCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle(
                localized("Connection Note", "连接提示"),
                subtitle: localized(
                    "Nearby rooms use local peer-to-peer discovery. Join latency can vary depending on the environment.",
                    "附近房间使用本地点对点发现。加入速度会因环境不同而变化。"
                )
            )

            helperRow(
                icon: "wifi",
                title: localized("Local Discovery", "本地发现"),
                body: localized(
                    "The app looks for nearby host devices advertising the same room code.",
                    "应用会查找附近正在广播相同房间码的房主设备。"
                )
            )

            helperRow(
                icon: "iphone.gen3",
                title: localized("Multi-Device Testing", "多设备测试"),
                body: localized(
                    "This flow supports real devices. Missing seats can later be covered by bots or judge mode.",
                    "该流程支持真实设备测试。缺失座位可在后续由机器人或法官模式补足。"
                )
            )
        }
        .padding(18)
        .background(cardBackground)
    }

    private func helperRow(icon: String, title: String, body: String) -> some View {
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

    // MARK: - Actions

    private func joinRoom() {
        guard inputCode.count == 4 else { return }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        isSearching = true
        engine.roomCode = inputCode
        engine.isHost = false
        engine.multipeerManager.targetRoomCode = inputCode
        engine.multipeerManager.startJoining()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            engine.isNavigatingToLobby = true
        }
    }

    // MARK: - Localization

    private func localized(_ english: String, _ chinese: String) -> String {
        currentLanguage == .english ? english : chinese
    }
}
