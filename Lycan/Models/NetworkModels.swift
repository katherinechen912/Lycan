import Foundation

// MARK: - Sync Message Type
enum SyncMessageType: String, Codable {
    case publicState
    case privateState
    case actionIntent
}

// MARK: - Root Sync Payload
struct LycanSyncPayload: Codable {
    let type: String
    let data: Data
}

// MARK: - Public Player State
struct PublicPlayerState: Identifiable, Codable, Hashable {
    let id: UUID
    let seatNumber: Int
    let name: String
    let isAlive: Bool
    let isSheriff: Bool
}

// MARK: - Public Game Snapshot
// This snapshot is safe to broadcast to all peers.
struct PublicGameSnapshot: Codable, Hashable {
    let currentPhase: GamePhase
    let players: [PublicPlayerState]
    let dayCount: Int
    let publicCasualtySeats: [Int]

    let isSheriffVote: Bool
    let sheriffCandidateSeats: [Int]
    let sheriffRespondedSeats: [Int]

    let discussionEndsAt: Date?
    let sheriffSignupEndsAt: Date?
    let voteEndsAt: Date?

    let winner: String?
    let recentVoteAnnouncement: String?

    let speechOrder: [Int]
    let startingDiceSeat: Int?
    let isClockwise: Bool

    let currentSpeakerSeat: Int?
    let speakerEndsAt: Date?

    let voteLogLines: [String]
    let submittedVoteSeats: [Int]
    let pendingVoteSeats: [Int]

    let revealedIdiotSeats: [Int]
}

// MARK: - Private Player Snapshot
// This snapshot is sent only to one specific player seat.
struct PrivatePlayerSnapshot: Codable, Hashable {
    let seatNumber: Int
    let roleName: String
    let canActNow: Bool
    let activeRole: RoleID?

    let privateMessage: String?
    let privateResult: String?

    let hunterCanShoot: Bool

    let roleRevealPending: Bool
    let roleRevealComplete: Bool

    let witchVictimSeat: Int?
    let witchHasElixir: Bool
    let witchHasPoison: Bool

    let requiresResultAcknowledgement: Bool
}

// MARK: - Player Action Kind
enum PlayerActionKind: String, Codable {
    case acknowledgeRoleReveal
    case confirmNightSelection
    case skipNightAction

    case useElixir
    case usePoison
    case acknowledgePrivateResult

    case castVote

    case sheriffOptIn
    case sheriffOptOut
}

// MARK: - Player Action Intent
// This is the client-to-host command envelope.
struct PlayerActionIntent: Codable, Hashable {
    let seatNumber: Int
    let kind: PlayerActionKind
    let targetSeat: Int?
}
