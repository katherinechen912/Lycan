import SwiftUI

// MARK: - Create Room View
// Stable hosting screen using fullScreenCover instead of push navigation.

struct CreateRoomView: View {
    @Bindable var engine: GameEngine
    @Bindable var appState: AppState

    @State private var debugMessage: String = "Create screen loaded"

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    private var selectedBoard: BoardConfig? {
        engine.availableBoards.first(where: { $0.id == engine.currentBoardId })
    }

    private var boardDisplayName: String {
        if appState.language == .chinese {
            return selectedBoard?.title_zh ?? "选择板子"
        } else {
            return selectedBoard?.title_en ?? "Select Board"
        }
    }

    private var boardSubtitle: String {
        let count = selectedBoard?.playerCount ?? 4
        return appState.localized(
            "Switch board",
            "切换板子"
        ) + " · \(count)P"
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    pageHeader
                    boardSelectionCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 28)
            }
        }
        .navigationBarHidden(true)
        .safeAreaInset(edge: .bottom) {
            openRoomButton
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 8)
                .background(Color.clear)
        }
        .fullScreenCover(isPresented: $engine.isNavigatingToLobby)
        {
            GameLobbyView(engine: engine, appState: appState)
        }
        .onAppear {
            debugMessage = "Create screen loaded"

            if engine.availableBoards.isEmpty {
                engine.loadBoards()
            }
        }
    }

    // MARK: - Header

    private var pageHeader: some View {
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

                Image(systemName: "flame.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(palette.primary)
            }

            VStack(spacing: 8) {
                Text(appState.localized("CREATE ROOM", "创建房间"))
                    .font(.system(size: 30, weight: .black, design: .serif))
                    .foregroundColor(.white)
                    .tracking(1.2)

                Text(appState.localized(
                    "Host a room and invite players with a code.",
                    "创建房间并用房间码邀请玩家。"
                ))
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.66))
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.80)
                .padding(.horizontal, 28)
            }
        }
    }

    // MARK: - Board Selection

    private var boardSelectionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle(
                appState.localized("Select Board", "选择板子"),
                subtitle: appState.localized(
                    "Choose the board you want to host.",
                    "选择你要主持的板子。"
                )
            )

            Menu {
                if engine.availableBoards.isEmpty {
                    Text(appState.localized("Loading...", "加载中..."))
                } else {
                    ForEach(engine.availableBoards, id: \.id) { board in
                        Button(action: {
                            engine.currentBoardId = board.id
                            debugMessage = "Board = \(board.id)"
                        }) {
                            let name = appState.language == .chinese
                                ? (board.title_zh ?? "未知板子")
                                : (board.title_en ?? "Unnamed Board")
                            let count = board.playerCount ?? 0
                            Text("\(name) (\(count)P)")
                        }
                    }
                }
            } label: {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(boardDisplayName)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)

                        Text(boardSubtitle)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white.opacity(0.56))
                            .lineLimit(1)
                            .minimumScaleFactor(0.80)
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
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(cardBackground)
    }

    // MARK: - Open Room Button

    private var openRoomButton: some View {
        Button(action: openRoom) {
            Text(appState.localized("OPEN ROOM", "开启房间"))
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
        .buttonStyle(.plain)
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

    // MARK: - Action

    private func openRoom() {
        let code = String(format: "%04d", Int.random(in: 0...9999))
        debugMessage = "Hosting \(code)"

        engine.multipeerManager.startHosting(code: code)
        engine.hostRoom(boardId: engine.currentBoardId, code: code)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            engine.isNavigatingToLobby = true
        }

        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
}
