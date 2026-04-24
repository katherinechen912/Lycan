import SwiftUI

// MARK: - Judge Setup View
// Single-device configuration flow for:
// - local demonstration
// - board simulation
// - development testing without requiring full device count

struct JudgeSetupView: View {
    @Bindable var engine: GameEngine
    @Bindable var appState: AppState

    @State private var playerNames: [String] = []
    @State private var navigateToGame = false

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    private var requiredCount: Int {
        let board = engine.availableBoards.first(where: { $0.id == engine.currentBoardId })
        return board?.playerCount ?? 4
    }

    private var selectedBoardName: String {
        let board = engine.availableBoards.first(where: { $0.id == engine.currentBoardId })
        if appState.language == .chinese {
            return board?.title_zh ?? "选择板子"
        } else {
            return board?.title_en ?? "Select Board"
        }
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    headerSection
                    boardSelectionCard
                    seatsCard
                    startButton
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 28)
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToGame) {
            GameView(engine: engine, appState: appState)
        }
        .onAppear {
            if engine.availableBoards.isEmpty {
                engine.loadBoards()
            }

            if playerNames.isEmpty {
                adjustPlayerListToBoard()
            }
        }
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

                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(palette.primary)
            }

            VStack(spacing: 8) {
                Text(appState.localized("JUDGE MODE", "法官模式"))
                    .font(.system(size: 30, weight: .black, design: .serif))
                    .foregroundColor(.white)

                Text(appState.localized(
                    "Single-device local simulation for development, demo and rule testing.",
                    "用于开发、演示与规则测试的单设备本地模拟流程。"
                ))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.66))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            }
        }
    }

    // MARK: - Board Selection

    private var boardSelectionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Select Board", "选择板子"),
                subtitle: appState.localized(
                    "Choose which board to simulate on a single device.",
                    "选择要在单设备上模拟的板子。"
                )
            )

            Menu {
                if engine.availableBoards.isEmpty {
                    Text(appState.localized("Loading...", "加载中..."))
                } else {
                    ForEach(engine.availableBoards, id: \.id) { board in
                        Button(action: {
                            engine.currentBoardId = board.id
                            adjustPlayerListToBoard()
                        }) {
                            let boardName = appState.language == .chinese
                                ? (board.title_zh ?? "未知板子")
                                : (board.title_en ?? "Unnamed Board")
                            let count = board.playerCount ?? 0
                            Text("\(boardName) (\(count)P)")
                        }
                    }
                }
            } label: {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(selectedBoardName)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)

                        Text(appState.localized(
                            "\(requiredCount) Players",
                            "\(requiredCount) 人板"
                        ))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white.opacity(0.56))
                    }

                    Spacer()

                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.white.opacity(0.08))
                            .frame(width: 42, height: 42)

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                }
                .padding(16)
                .background(Color.white.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
                .cornerRadius(18)
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - Seats

    private var seatsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Seat Setup", "座位设置"),
                subtitle: appState.localized(
                    "Edit seat names or auto-fill defaults before launching the local simulation.",
                    "在启动本地模拟前编辑座位名，或自动填充默认名字。"
                )
            )

            HStack {
                Text(appState.localized("Configured Seats", "已配置座位"))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)

                Spacer()

                Text("\(playerNames.count) / \(requiredCount)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(playerNames.count == requiredCount ? palette.success : .orange)
            }

            ForEach(Array(playerNames.enumerated()), id: \.offset) { index, _ in
                seatRow(index: index)
            }

            HStack(spacing: 12) {
                Button(action: addSeatIfPossible) {
                    secondaryCapsuleLabel(appState.localized("ADD PLAYER", "添加玩家"))
                }
                .disabled(playerNames.count >= requiredCount)
                .opacity(playerNames.count < requiredCount ? 1.0 : 0.45)

                Button(action: adjustPlayerListToBoard) {
                    secondaryCapsuleLabel(appState.localized("AUTO FILL", "自动填充"))
                }

                Button(action: trimSeatsToBoard) {
                    secondaryCapsuleLabel(appState.localized("RESET COUNT", "重置人数"))
                }
            }
        }
        .padding(18)
        .background(cardBackground)
    }

    private func seatRow(index: Int) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 34, height: 34)

                Text("\(index + 1)")
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }

            TextField("Player \(index + 1)", text: Binding(
                get: { playerNames[index] },
                set: { playerNames[index] = $0 }
            ))
            .padding(.horizontal, 14)
            .padding(.vertical, 14)
            .background(Color.white.opacity(0.05))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .cornerRadius(16)
            .foregroundColor(.white)

            if playerNames.count > 1 {
                Button(action: {
                    playerNames.remove(at: index)
                }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.red.opacity(0.9))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Start

    private var startButton: some View {
        Button(action: startJudgeGame) {
            Text(appState.localized("START LOCAL GAME", "开始本地游戏"))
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
        .disabled(playerNames.count != requiredCount)
        .opacity(playerNames.count == requiredCount ? 1.0 : 0.55)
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

    private func secondaryCapsuleLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .black, design: .monospaced))
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.08))
            .overlay(
                Capsule()
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
            .clipShape(Capsule())
    }

    // MARK: - Actions

    private func addSeatIfPossible() {
        guard playerNames.count < requiredCount else { return }
        playerNames.append("Player \(playerNames.count + 1)")
    }

    private func trimSeatsToBoard() {
        if playerNames.count > requiredCount {
            playerNames = Array(playerNames.prefix(requiredCount))
        } else if playerNames.count < requiredCount {
            adjustPlayerListToBoard()
        }
    }

    private func adjustPlayerListToBoard() {
        let target = requiredCount

        if playerNames.count < target {
            for i in (playerNames.count + 1)...target {
                playerNames.append("Player \(i)")
            }
        } else if playerNames.count > target {
            playerNames = Array(playerNames.prefix(target))
        }
    }

    private func startJudgeGame() {
        let normalizedNames = playerNames.enumerated().map { index, rawName in
            let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Player \(index + 1)" : trimmed
        }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        engine.setupJudgeGame(playerNames: normalizedNames, boardId: engine.currentBoardId)
        engine.startGame()
        navigateToGame = true
    }
}
