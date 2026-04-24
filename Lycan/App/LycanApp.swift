import SwiftUI

// MARK: - Root App Entry
// This file owns the long-lived application state objects:
// - AppState
// - GameEngine
//
// They are created once here so the app does not accidentally recreate
// networking or game state during SwiftUI view refreshes.

@main
struct LycanApp: App {
    @State private var appState = AppState()
    @State private var engine = GameEngine()

    var body: some Scene {
        WindowGroup {
            Group {
                if !appState.hasSeenSplash {
                    SplashView(appState: appState)

                } else if !appState.isLoggedIn {
                    LoginView(appState: appState)

                } else {
                    MainTabView(engine: engine, appState: appState)
                }
            }
            .preferredColorScheme(.dark)
            .onAppear {
                JudgeSpeechManager.shared.isEnabled = appState.isVoiceEnabled
            }
            .onChange(of: appState.isVoiceEnabled) { _, newValue in
                JudgeSpeechManager.shared.isEnabled = newValue
                if !newValue {
                    JudgeSpeechManager.shared.stopSpeaking()
                }
            }
        }
    }
}
