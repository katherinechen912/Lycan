import Foundation
import Observation

// MARK: - App Language
enum AppLanguage: String, CaseIterable, Codable {
    case english
    case chinese

    var localeIdentifier: String {
        switch self {
        case .english:
            return "en-US"
        case .chinese:
            return "zh-CN"
        }
    }

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .chinese:
            return "中文"
        }
    }
}

// MARK: - App Theme
enum AppTheme: String, CaseIterable, Codable {
    case crimson
    case cyan
    case violet
    case gold

    var displayName: String {
        switch self {
        case .crimson:
            return "Crimson"
        case .cyan:
            return "Cyan"
        case .violet:
            return "Violet"
        case .gold:
            return "Gold"
        }
    }
}

// MARK: - App State
// Central observable app state for product-level settings and lightweight local profile data.

@Observable
final class AppState {
    // MARK: - Keys

    private enum StorageKey {
        static let hasSeenSplash = "lycan_has_seen_splash"
        static let isLoggedIn = "lycan_is_logged_in"
        static let userName = "lycan_user_name"
        static let userEmail = "lycan_user_email"
        static let language = "lycan_app_language"
        static let theme = "lycan_app_theme"
        static let isVoiceEnabled = "lycan_voice_enabled"
    }

    // MARK: - Persistent UI / Product State

    var hasSeenSplash: Bool {
        didSet { UserDefaults.standard.set(hasSeenSplash, forKey: StorageKey.hasSeenSplash) }
    }

    var isLoggedIn: Bool {
        didSet { UserDefaults.standard.set(isLoggedIn, forKey: StorageKey.isLoggedIn) }
    }

    var userName: String {
        didSet { UserDefaults.standard.set(userName, forKey: StorageKey.userName) }
    }

    var userEmail: String {
        didSet { UserDefaults.standard.set(userEmail, forKey: StorageKey.userEmail) }
    }

    var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: StorageKey.language) }
    }

    var theme: AppTheme {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: StorageKey.theme) }
    }

    var isVoiceEnabled: Bool {
        didSet { UserDefaults.standard.set(isVoiceEnabled, forKey: StorageKey.isVoiceEnabled) }
    }

    // MARK: - Init

    init() {
        let defaults = UserDefaults.standard

        // Remove legacy large avatar data from older builds.
        defaults.removeObject(forKey: "lycan_profile_avatar_data")

        self.hasSeenSplash = defaults.object(forKey: StorageKey.hasSeenSplash) as? Bool ?? false

        self.isLoggedIn = defaults.object(forKey: StorageKey.isLoggedIn) as? Bool ?? false
        self.userName = defaults.string(forKey: StorageKey.userName) ?? "Player"
        self.userEmail = defaults.string(forKey: StorageKey.userEmail) ?? ""
        self.language = AppLanguage(rawValue: defaults.string(forKey: StorageKey.language) ?? "") ?? .english
        self.theme = AppTheme(rawValue: defaults.string(forKey: StorageKey.theme) ?? "") ?? .crimson
        self.isVoiceEnabled = defaults.object(forKey: StorageKey.isVoiceEnabled) as? Bool ?? true
    }

    // MARK: - Localization Helper

    func localized(_ english: String, _ chinese: String) -> String {
        switch language {
        case .english:
            return english
        case .chinese:
            return chinese
        }
    }

    // MARK: - Convenience

    func cycleTheme() {
        let all = AppTheme.allCases
        guard let index = all.firstIndex(of: theme) else {
            theme = .crimson
            return
        }

        let nextIndex = (index + 1) % all.count
        theme = all[nextIndex]
    }

    func toggleLanguage() {
        language = (language == .english) ? .chinese : .english
    }

    func resetSessionPresentationState() {
        hasSeenSplash = false
    }

    func logout() {
        isLoggedIn = false
    }
}
