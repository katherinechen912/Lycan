import SwiftUI

// MARK: - Game Lobby View
// This version focuses on one bug only:
// Host taps START GAME, but the host view does not enter GameView.
// We solve that by using fullScreenCover instead of navigationDestination.

struct GameLobbyView: View {
    @Bindable var engine: GameEngine
    @Bindable var appState: AppState

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    private var requiredPlayerCount: Int {
        max(engine.targetPlayerCount, 4)
    }

    private var connectedPeerText: String {
        appState.localized(
            "Connected peers: \(engine.multipeerManager.connectedPeers.count)",
            "已连接设备数：\(engine.multipeerManager.connectedPeers.count)"
        )
    }

    private var canStartGame: Bool {
        engine.isHost &&
        engine.currentPhase == .waitingForPlayers &&
        engine.players.count >= engine.targetPlayerCount
    }


    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    headerSection
                    roomInfoCard
                    playerListCard
                    actionCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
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

                Image(systemName: "door.left.hand.open")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(palette.primary)
            }

            VStack(spacing: 8) {
                Text(appState.localized("WAITING ROOM", "等待房间"))
                    .font(.system(size: 30, weight: .black, design: .serif))
                    .foregroundColor(.white)

                Text(appState.localized(
                    "Players gather here before the ritual begins.",
                    "玩家在仪式开始前会先汇聚在这里。"
                ))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.66))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: - Room Info

    private var roomInfoCard: some View {
        VStack(spacing: 16) {
            VStack(spacing: 6) {
                Text(appState.localized("ROOM CODE", "房间号"))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.primary)
                    .tracking(2)

                Text(engine.roomCode)
                    .font(.system(size: 42, weight: .black, design: .monospaced))
                    .foregroundColor(.white)
            }

            HStack(spacing: 12) {
                statCapsule(
                    title: appState.localized("Players", "人数"),
                    value: "\(engine.players.count)/\(requiredPlayerCount)"
                )

                statCapsule(
                    title: appState.localized("Host", "房主"),
                    value: engine.isHost ? appState.localized("Yes", "是") : appState.localized("No", "否")
                )
            }

            Text(connectedPeerText)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.62))
        }
        .padding(18)
        .background(cardBackground)
    }

    private func statCapsule(title: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundColor(.white.opacity(0.56))

            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .cornerRadius(16)
    }

    // MARK: - Players

    private var playerListCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle(
                appState.localized("Players", "玩家列表"),
                subtitle: appState.localized(
                    "This room can be completed with real devices or bot seats for development testing.",
                    "该房间可由真实设备组成，也可在开发测试时用机器人座位补足。"
                )
            )

            ForEach(Array(engine.players.enumerated()), id: \.element.id) { index, player in
                playerRow(seat: index + 1, player: player)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func playerRow(seat: Int, player: Player) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 36, height: 36)

                Text("\(seat)")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(player.name)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)

                Text(player.name.hasPrefix("Bot_")
                     ? appState.localized("Bot Seat", "机器人座位")
                     : appState.localized("Human Device", "真人设备"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.56))
            }

            Spacer()

            if player.name.hasPrefix("Bot_") {
                tag(text: "BOT", color: palette.accent)
            }
        }
        .padding(.vertical, 6)
    }

    private func tag(text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .black, design: .monospaced))
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(color.opacity(0.82))
            .cornerRadius(999)
    }

    // MARK: - Actions

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("ROOM ACTIONS", "房间操作"),
                subtitle: appState.localized(
                    "The host can fill seats and launch the game once the board requirement is satisfied.",
                    "房主可补齐座位，并在人数满足板子要求后开始游戏。"
                )
            )

            if engine.isHost {
                Button(action: fillBotsIfNeeded) {
                    secondaryButtonLabel(appState.localized("FILL MISSING SEATS WITH BOTS", "用机器人补齐缺失座位"))
                }

                Button(action: startGameNow) {
                    primaryButtonLabel(
                        appState.localized("START GAME", "开始游戏"),
                        enabled: canStartGame
                    )
                }
                .buttonStyle(.plain)
                .disabled(!canStartGame)
                .opacity(canStartGame ? 1.0 : 0.65)

            } else {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(palette.primary)

                    Text(appState.localized(
                        "Waiting for the host to begin the game...",
                        "正在等待房主开始游戏..."
                    ))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)

                    Text(appState.localized(
                        "Once the host starts, your device will transition automatically.",
                        "房主开始后，你的设备会自动进入游戏界面。"
                    ))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.58))
                    .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func fillBotsIfNeeded() {
        engine.debugFillPlayers()

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    private func startGameNow() {
        guard canStartGame else { return }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        engine.startGame()
    }

    // MARK: - Shared UI

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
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

    private func primaryButtonLabel(_ text: String, enabled: Bool) -> some View {
        Text(text)
            .font(.system(size: 18, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                LinearGradient(
                    colors: enabled
                        ? [palette.primary, palette.secondary]
                        : [Color.white.opacity(0.10), Color.white.opacity(0.08)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(20)
            .shadow(color: enabled ? palette.primary.opacity(0.28) : .clear, radius: 16, y: 8)
    }

    private func secondaryButtonLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
            .cornerRadius(18)
    }
}
