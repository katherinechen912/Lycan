import Foundation

// MARK: - Game Phases
/// Defines the high-level state machine of the game session.
/// This version is aligned with the newer private/public sync architecture.
enum GamePhase: String, Codable {
    case waitingForPlayers = "Waiting in Lobby"
    case assigningRoles = "Assigning Roles"
    case roleReveal = "Role Reveal"
    case nightPhase = "Night Phase"
    case sheriffElection = "Sheriff Election"
    case casualtyAnnouncement = "Casualty Announcement"
    case daySpeechSetup = "Day Speech Setup"
    case dayDiscussion = "Day Discussion"
    case dayVoting = "Exile Voting"
    case gameOver = "Game Over"
}

// MARK: - Core Role IDs
/// Absolute system identifiers used by the engine and JSON night steps.
/// These identifiers should stay stable and logic-facing.
enum RoleID: String, Codable, Equatable, CaseIterable {
    case villager
    case werewolf
    case seer
    case witch
    case hunter
    case idiot
    case guardRole = "guard"
    case whiteWolfKing
    case wolfKing
    case dreamCatcher
    case mechWolf
    case spiritCaller
    case poisoner
    case maskedMan
    case treasureThief
}

// MARK: - Night Step Configuration
enum WakeTiming: String, Codable {
    case everyNight
    case firstNightOnly
}

enum FakeWakePolicy: String, Codable {
    case always
    case never
}

/// A single structured step in the night sequence loaded from Boards.json.
struct NightStep: Codable {
    let actorId: RoleID
    let actionKey: String
    let timing: WakeTiming
    let fakeWakePolicy: FakeWakePolicy
    let panelKey: String

    let judgeScript_zh: String?
    let judgeScript_en: String?
}

// MARK: - Runtime Player State
struct Player: Identifiable, Codable {
    var id = UUID()
    var name: String
    var role: RoleType?

    var isAlive: Bool = true
    var isSheriff: Bool = false
    var hasSheriffRun: Bool = false
}

// MARK: - Legacy Role Type Bridge
/// This enum remains the bridge between older UI code and the newer RoleID logic.
/// Keep the raw values exactly aligned with Boards.json role names.
enum RoleType: String, CaseIterable, Codable {
    case villager = "Villager"
    case werewolf = "Werewolf"
    case seer = "Seer"
    case witch = "Witch"
    case hunter = "Hunter"
    case idiot = "Idiot"
    case guardRole = "Guard"
    case whiteWolfKing = "White Wolf King"
    case wolfKing = "Wolf King"
    case dreamCatcher = "Dream Catcher"
    case mechWolf = "Mech Wolf"
    case spiritCaller = "Spirit Caller"
    case poisoner = "Poisoner"
    case maskedMan = "Masked Man"
    case treasureThief = "Treasure Thief"
}
