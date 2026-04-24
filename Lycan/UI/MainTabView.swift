import SwiftUI

// MARK: - Main Tab View
// Primary product shell with five tabs.
// IMPORTANT:
// GameView must be presented from this root shell instead of from a lower page,
// so the host/client do not fall back to Join/Create tabs when the phase changes.

struct MainTabView: View {
    @Bindable var engine: GameEngine
    @Bindable var appState: AppState

    @State private var selectedTab: MainTab = .join
    @State private var hasSetNetworkIdentity = false

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    // Present the actual game globally from the root shell.
    // As soon as the engine leaves waitingForPlayers, all devices should show GameView.
    private var shouldPresentGameView: Binding<Bool> {
        Binding(
            get: { engine.currentPhase != .waitingForPlayers },
            set: { _ in }
        )
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            TabView(selection: $selectedTab) {
                NavigationStack {
                    ContentView(engine: engine)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .tabItem {
                    Image(systemName: "house.fill")
                    Text(appState.localized("Join", "加入"))
                }
                .tag(MainTab.join)

                NavigationStack {
                    CreateRoomView(engine: engine, appState: appState)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .tabItem {
                    Image(systemName: "plus.app.fill")
                    Text(appState.localized("Create", "创建"))
                }
                .tag(MainTab.create)

                NavigationStack {
                    JudgeSetupView(engine: engine, appState: appState)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .tabItem {
                    Image(systemName: "shield.lefthalf.filled")
                    Text(appState.localized("Judge", "法官"))
                }
                .tag(MainTab.judge)

                NavigationStack {
                    GrimoireView(appState: appState)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .tabItem {
                    Image(systemName: "book.closed.fill")
                    Text(appState.localized("Grimoire", "法典"))
                }
                .tag(MainTab.grimoire)

                NavigationStack {
                    DossierView(engine: engine, appState: appState)
                        .navigationBarTitleDisplayMode(.inline)
                }
                .tabItem {
                    Image(systemName: "person.crop.rectangle.fill")
                    Text(appState.localized("Dossier", "档案"))
                }
                .tag(MainTab.dossier)
            }
            .tint(palette.primary)
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: shouldPresentGameView) {
            GameView(engine: engine, appState: appState)
        }
        .onAppear {
            if !hasSetNetworkIdentity {
                let nickname = appState.userName.isEmpty ? "Player" : appState.userName
                engine.connectNetwork(as: nickname)
                hasSetNetworkIdentity = true
                print("[MainTabView] Network identity set to '\(nickname)'")
            }
        }
    }
}

// MARK: - Main Tab Enum
enum MainTab: Hashable {
    case join
    case create
    case judge
    case grimoire
    case dossier
}
