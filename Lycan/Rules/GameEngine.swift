import SwiftUI
import Foundation
import UIKit
import MultipeerConnectivity

@Observable
class GameEngine {

    // MARK: - Core State
    var currentPhase: GamePhase = .waitingForPlayers
    var players: [Player] = []
    var localPlayerID: UUID?
    var targetPlayerCount: Int = 4
    var availableBoards: [BoardConfig] = []
    var currentBoardId: String = "board_4_mvp"
    var multipeerManager: MultipeerManager
    var roomCode: String = ""
    var isHost: Bool = false

    // MARK: - Shared Game Variables
    var isNavigatingToLobby = false
    var actionLog: [String] = []
    var selectedTargetSeat: Int? = nil
    var winner: String? = nil

    var nightVictims: [Int] = []
    var poisonedVictim: Int? = nil
    var publicCasualtySeats: [Int] = []

    var witchHasElixir = true
    var witchHasPoison = true
    var lastGuardedSeat: Int? = nil
    var lastDreamedSeat: Int? = nil

    var dayCount: Int = 1

    // MARK: - Speech / Discussion
    var speechOrder: [Int] = []
    var isClockwise: Bool = true
    var startingDiceSeat: Int? = nil

    var currentSpeakerIndex: Int = 0
    var currentSpeakerSeat: Int? = nil
    var speakerEndsAt: Date? = nil
    let speechSecondsPerPlayer: TimeInterval = 120

    // MARK: - Voting
    var votingQueue: [Int] = []
    var collectedVotes: [Int: Int] = [:]
    var isSheriffVote: Bool = false
    var sheriffCandidateSeats: [Int] = []
    var sheriffIntentResponses: [Int: Bool] = [:]

    var voteLogLines: [String] = []
    var submittedVoteSeats: Set<Int> = []

    // MARK: - Public Synced Helper State
    var publicPendingVoteSeats: [Int] = []
    var publicSheriffRespondedSeats: [Int] = []
    var publicRevealedIdiotSeats: [Int] = []

    // MARK: - Night Phase
    var activeRoleAtNight: RoleID? = nil
    var nightSequence: [NightStep] = []
    var hunterCanShoot: Bool = true

    // MARK: - Private Multiplayer State
    var mySeatNumber: Int? = nil
    var peerSeatMap: [String: Int] = [:]

    var localPrivateRole: RoleType? = nil
    var localPrivateMessage: String? = nil
    var localPrivateResult: String? = nil
    var localCanActNow: Bool = false
    var localRoleRevealPending: Bool = false
    var localRoleRevealComplete: Bool = false
    var localWitchVictimSeat: Int? = nil
    var localRequiresResultAcknowledgement: Bool = false

    var revealedSeats: Set<Int> = []
    var privateResultsBySeat: [Int: String] = [:]
    var pendingNightAcknowledgementSeat: Int? = nil
    var pendingNightAcknowledgementTarget: Int? = nil

    // MARK: - Timers
    var discussionEndsAt: Date? = nil
    var sheriffSignupEndsAt: Date? = nil
    var voteEndsAt: Date? = nil

    let dayDiscussionDuration: TimeInterval = 120
    let sheriffSignupVisibleSeconds: TimeInterval = 5
    let sheriffSignupGraceSeconds: TimeInterval = 2

    // Development-friendly voting time.
    let voteVisibleSeconds: TimeInterval = 20
    let voteGraceSeconds: TimeInterval = 0

    // MARK: - Vote Announcement
    var recentVoteAnnouncement: String? = nil
    private var pendingVoteAnnouncements: [String] = []

    // MARK: - Work Items
    @ObservationIgnored var discussionWorkItem: DispatchWorkItem?
    @ObservationIgnored var sheriffSignupWorkItem: DispatchWorkItem?
    @ObservationIgnored var voteWorkItem: DispatchWorkItem?
    @ObservationIgnored var voteAnnouncementWorkItem: DispatchWorkItem?
    @ObservationIgnored var speakerWorkItem: DispatchWorkItem?

    @ObservationIgnored lazy var nightManager = NightPhaseManager(engine: self)

    init() {
        multipeerManager = MultipeerManager(displayName: "Temp_\(Int.random(in: 100...999))")
        setupNetworkListener()
        print("[Engine] GameEngine initialized.")
    }

    // MARK: - Convenience

    var isJudgeSession: Bool {
        roomCode == "LOCAL"
    }

    func roleID(from role: RoleType?) -> RoleID? {
        switch role {
        case .villager:
            return .villager
        case .werewolf:
            return .werewolf
        case .seer:
            return .seer
        case .witch:
            return .witch
        case .hunter:
            return .hunter
        case .idiot:
            return .idiot
        case .guardRole:
            return .guardRole
        case .whiteWolfKing:
            return .whiteWolfKing
        case .wolfKing:
            return .wolfKing
        case .dreamCatcher:
            return .dreamCatcher
        case .mechWolf:
            return .mechWolf
        case .spiritCaller:
            return .spiritCaller
        case .poisoner:
            return .poisoner
        case .maskedMan:
            return .maskedMan
        case .treasureThief:
            return .treasureThief
        case .none:
            return nil
        }
    }

    func isWolfRole(_ role: RoleType?) -> Bool {
        role == .werewolf ||
        role == .whiteWolfKing ||
        role == .wolfKing ||
        role == .mechWolf
    }

    func aliveSeatNumbers() -> [Int] {
        players.enumerated().compactMap { index, player in
            player.isAlive ? index + 1 : nil
        }
    }

    func isBotSeat(_ seatNumber: Int) -> Bool {
        guard seatNumber > 0 && seatNumber <= players.count else { return false }
        return players[seatNumber - 1].name.hasPrefix("Bot_")
    }

    func currentPendingVoteSeats() -> [Int] {
        isHost ? votingQueue : publicPendingVoteSeats
    }

    func currentSheriffRespondedSeats() -> [Int] {
        isHost ? Array(sheriffIntentResponses.keys).sorted() : publicSheriffRespondedSeats
    }

    // MARK: - Judge Script Access

    func currentJudgeScript(language: AppLanguage) -> String? {
        guard let step = nightManager.currentStep else { return nil }
        return language == .chinese ? step.judgeScript_zh : step.judgeScript_en
    }

    func activeRoleDisplayName(language: AppLanguage) -> String {
        guard let roleId = activeRoleAtNight else { return "..." }

        let names: [RoleID: (zh: String, en: String)] = [
            .werewolf: ("狼人", "WEREWOLF"),
            .seer: ("预言家", "SEER"),
            .witch: ("女巫", "WITCH"),
            .hunter: ("猎人", "HUNTER"),
            .guardRole: ("守卫", "GUARD"),
            .dreamCatcher: ("摄梦人", "DREAM CATCHER"),
            .mechWolf: ("机械狼", "MECH WOLF"),
            .spiritCaller: ("通灵师", "SPIRIT CALLER"),
            .treasureThief: ("盗宝大师", "TREASURE THIEF"),
            .poisoner: ("毒师", "POISONER"),
            .whiteWolfKing: ("白狼王", "WHITE WOLF KING"),
            .wolfKing: ("狼王", "WOLF KING"),
            .idiot: ("白痴", "IDIOT"),
            .villager: ("平民", "VILLAGER"),
            .maskedMan: ("蒙面人", "MASKED MAN")
        ]

        let pair = names[roleId] ?? (zh: roleId.rawValue, en: roleId.rawValue.uppercased())
        return language == .chinese ? pair.zh : pair.en
    }

    // MARK: - Network Identity

    func connectNetwork(as nickname: String) {
        multipeerManager.stop()
        multipeerManager = MultipeerManager(displayName: nickname)
        setupNetworkListener()
        print("[Engine] Network identity set to '\(nickname)'")
    }


    // MARK: - Network Listener

    private func setupNetworkListener() {
        multipeerManager.onDataReceived = { [weak self] peerName, payload in
            DispatchQueue.main.async {
                self?.handleIncomingPayload(from: peerName, payload: payload)
            }
        }

        multipeerManager.onPeerConnected = { [weak self] peerName in
            DispatchQueue.main.async {
                guard let self else { return }
                guard self.isHost else { return }
                guard self.currentPhase == .waitingForPlayers else { return }

                if !self.players.contains(where: { $0.name == peerName }) {
                    let newPlayer = Player(name: peerName, role: nil)
                    self.players.append(newPlayer)
                    self.peerSeatMap[peerName] = self.players.count
                }

                self.syncNetworkSnapshots()
            }
        }

        multipeerManager.onPeerDisconnected = { [weak self] peerName in
            DispatchQueue.main.async {
                guard let self else { return }

                if self.currentPhase == .waitingForPlayers,
                   let seat = self.peerSeatMap[peerName],
                   seat > 1,
                   seat <= self.players.count {
                    self.players.remove(at: seat - 1)
                    self.rebuildPeerSeatMap()
                    self.syncNetworkSnapshots()
                }
            }
        }
    }

    private func rebuildPeerSeatMap() {
        peerSeatMap.removeAll()

        for (index, player) in players.enumerated() {
            let seatNumber = index + 1
            if seatNumber == 1 { continue }
            if player.name.hasPrefix("Bot_") { continue }
            peerSeatMap[player.name] = seatNumber
        }
    }

    private func handleIncomingPayload(from peerName: String, payload: LycanSyncPayload) {
        switch payload.type {
        case SyncMessageType.publicState.rawValue:
            guard let snapshot = try? JSONDecoder().decode(PublicGameSnapshot.self, from: payload.data) else { return }
            applyPublicSnapshot(snapshot)

        case SyncMessageType.privateState.rawValue:
            guard let snapshot = try? JSONDecoder().decode(PrivatePlayerSnapshot.self, from: payload.data) else { return }
            applyPrivateSnapshot(snapshot)

        case SyncMessageType.actionIntent.rawValue:
            guard isHost else { return }
            guard let intent = try? JSONDecoder().decode(PlayerActionIntent.self, from: payload.data) else { return }
            handleActionIntent(from: peerName, intent: intent)

        default:
            break
        }
    }

    // MARK: - Snapshot Apply

    private func applyPublicSnapshot(_ snapshot: PublicGameSnapshot) {
        currentPhase = snapshot.currentPhase
        dayCount = snapshot.dayCount
        publicCasualtySeats = snapshot.publicCasualtySeats

        isSheriffVote = snapshot.isSheriffVote
        sheriffCandidateSeats = snapshot.sheriffCandidateSeats
        publicSheriffRespondedSeats = snapshot.sheriffRespondedSeats

        discussionEndsAt = snapshot.discussionEndsAt
        sheriffSignupEndsAt = snapshot.sheriffSignupEndsAt
        voteEndsAt = snapshot.voteEndsAt

        winner = snapshot.winner
        recentVoteAnnouncement = snapshot.recentVoteAnnouncement

        speechOrder = snapshot.speechOrder
        startingDiceSeat = snapshot.startingDiceSeat
        isClockwise = snapshot.isClockwise

        currentSpeakerSeat = snapshot.currentSpeakerSeat
        speakerEndsAt = snapshot.speakerEndsAt

        voteLogLines = snapshot.voteLogLines
        submittedVoteSeats = Set(snapshot.submittedVoteSeats)
        publicPendingVoteSeats = snapshot.pendingVoteSeats
        publicRevealedIdiotSeats = snapshot.revealedIdiotSeats

        players = snapshot.players.map { publicPlayer in
            var player = Player(name: publicPlayer.name, role: nil)
            player.id = publicPlayer.id
            player.isAlive = publicPlayer.isAlive
            player.isSheriff = publicPlayer.isSheriff
            return player
        }
    }

    private func applyPrivateSnapshot(_ snapshot: PrivatePlayerSnapshot) {
        mySeatNumber = snapshot.seatNumber
        localPrivateRole = RoleType(rawValue: snapshot.roleName)
        localCanActNow = snapshot.canActNow
        localPrivateMessage = snapshot.privateMessage
        localPrivateResult = snapshot.privateResult
        hunterCanShoot = snapshot.hunterCanShoot

        localRoleRevealPending = snapshot.roleRevealPending
        localRoleRevealComplete = snapshot.roleRevealComplete

        localWitchVictimSeat = snapshot.witchVictimSeat
        witchHasElixir = snapshot.witchHasElixir
        witchHasPoison = snapshot.witchHasPoison

        localRequiresResultAcknowledgement = snapshot.requiresResultAcknowledgement
    }

    // MARK: - Snapshot Build

    private func canSeatActNow(_ seatNumber: Int) -> Bool {
        guard currentPhase == .nightPhase else { return false }
        guard seatNumber > 0 && seatNumber <= players.count else { return false }
        guard players[seatNumber - 1].isAlive else { return false }
        guard pendingNightAcknowledgementSeat == nil else { return false }
        guard let activeRoleAtNight else { return false }

        let role = players[seatNumber - 1].role

        if activeRoleAtNight == .werewolf {
            return isWolfRole(role)
        }

        return roleID(from: role) == activeRoleAtNight
    }

    private func privatePrompt(for seatNumber: Int) -> String? {
        switch currentPhase {
        case .roleReveal:
            if revealedSeats.contains(seatNumber) {
                return "Identity confirmed. Please close your eyes."
            } else {
                return "Tap the card to reveal your identity."
            }

        case .nightPhase:
            if pendingNightAcknowledgementSeat == seatNumber {
                return "Review your result, then close your eyes."
            }

            if canSeatActNow(seatNumber) {
                return currentJudgeScript(language: .english) ?? "It is your turn."
            } else {
                return "Close your eyes and wait."
            }

        case .sheriffElection:
            if isSheriffVote {
                return "Vote for one sheriff candidate or abstain."
            } else {
                return "Choose whether to run for sheriff."
            }

        case .daySpeechSetup:
            return "Waiting for speaking setup."

        case .dayDiscussion:
            return "Day discussion is in progress."

        case .dayVoting:
            return "Vote to exile one player or abstain."

        default:
            return nil
        }
    }

    private func makePublicSnapshot() -> PublicGameSnapshot {
        let publicPlayers = players.enumerated().map { index, player in
            PublicPlayerState(
                id: player.id,
                seatNumber: index + 1,
                name: player.name,
                isAlive: player.isAlive,
                isSheriff: player.isSheriff
            )
        }

        return PublicGameSnapshot(
            currentPhase: currentPhase,
            players: publicPlayers,
            dayCount: dayCount,
            publicCasualtySeats: publicCasualtySeats,
            isSheriffVote: isSheriffVote,
            sheriffCandidateSeats: sheriffCandidateSeats,
            sheriffRespondedSeats: Array(sheriffIntentResponses.keys).sorted(),
            discussionEndsAt: discussionEndsAt,
            sheriffSignupEndsAt: sheriffSignupEndsAt,
            voteEndsAt: voteEndsAt,
            winner: winner,
            recentVoteAnnouncement: recentVoteAnnouncement,
            speechOrder: speechOrder,
            startingDiceSeat: startingDiceSeat,
            isClockwise: isClockwise,
            currentSpeakerSeat: currentSpeakerSeat,
            speakerEndsAt: speakerEndsAt,
            voteLogLines: voteLogLines,
            submittedVoteSeats: Array(submittedVoteSeats).sorted(),
            pendingVoteSeats: votingQueue,
            revealedIdiotSeats: Array(boardRuleRuntime.revealedIdiotSeats).sorted()
        )
    }

    private func makePrivateSnapshot(for seatNumber: Int) -> PrivatePlayerSnapshot {
        let roleName = players[seatNumber - 1].role?.rawValue ?? "Unknown"

        let witchVictimSeat: Int? = {
            guard currentPhase == .nightPhase else { return nil }
            guard roleID(from: players[seatNumber - 1].role) == .witch else { return nil }
            return nightVictims.first
        }()

        return PrivatePlayerSnapshot(
            seatNumber: seatNumber,
            roleName: roleName,
            canActNow: canSeatActNow(seatNumber),
            activeRole: activeRoleAtNight,
            privateMessage: privatePrompt(for: seatNumber),
            privateResult: privateResultsBySeat[seatNumber],
            hunterCanShoot: hunterCanShoot,
            roleRevealPending: currentPhase == .roleReveal && !revealedSeats.contains(seatNumber),
            roleRevealComplete: currentPhase == .roleReveal && revealedSeats.contains(seatNumber),
            witchVictimSeat: witchVictimSeat,
            witchHasElixir: witchHasElixir,
            witchHasPoison: witchHasPoison,
            requiresResultAcknowledgement: pendingNightAcknowledgementSeat == seatNumber
        )
    }

    func syncNetworkSnapshots() {
        guard isHost else { return }

        let publicSnapshot = makePublicSnapshot()

        do {
            let data = try JSONEncoder().encode(publicSnapshot)
            let payload = LycanSyncPayload(type: SyncMessageType.publicState.rawValue, data: data)
            multipeerManager.sendPayloadToAll(payload)
        } catch {
            print("[Engine] Public snapshot encoding failed: \(error)")
        }

        for (peerName, seatNumber) in peerSeatMap {
            guard seatNumber > 0 && seatNumber <= players.count else { continue }

            let privateSnapshot = makePrivateSnapshot(for: seatNumber)
            do {
                let data = try JSONEncoder().encode(privateSnapshot)
                let payload = LycanSyncPayload(type: SyncMessageType.privateState.rawValue, data: data)
                multipeerManager.sendPayload(payload, toPeerName: peerName)
            } catch {
                print("[Engine] Private snapshot encoding failed for \(peerName): \(error)")
            }
        }

        if let hostSeat = mySeatNumber, hostSeat > 0 && hostSeat <= players.count {
            applyPrivateSnapshot(makePrivateSnapshot(for: hostSeat))
        }
    }

    func broadcastGameState() {
        syncNetworkSnapshots()
    }

    // MARK: - Board Loading

    func loadBoards() {
        if let response = GrimoireManager.load(filename: "Boards", as: BoardResponse.self) {
            availableBoards = response.boards ?? []
            if let firstId = availableBoards.first?.id {
                currentBoardId = firstId
            }
        }
    }

    // MARK: - Room Setup

    func hostRoom(boardId: String, code: String) {
        isHost = true
        currentBoardId = boardId
        roomCode = code

        if let response = GrimoireManager.load(filename: "Boards", as: BoardResponse.self),
           let board = response.boards?.first(where: { $0.id == boardId }) {
            targetPlayerCount = board.playerCount ?? 4
        }

        let hostNickname = multipeerManager.myPeerId.displayName
        let me = Player(name: hostNickname, role: nil)

        localPlayerID = me.id
        mySeatNumber = 1
        players = [me]
        peerSeatMap.removeAll()
        isNavigatingToLobby = true
    }

    func joinRoom(code: String) {
        isHost = false
        roomCode = code
        mySeatNumber = nil
        players = [Player(name: "Connecting...", role: nil)]
        isNavigatingToLobby = true
    }

    // MARK: - Seat Selection

    func selectTarget(seatNumber: Int) {
        guard seatNumber > 0 && seatNumber <= players.count else { return }
        guard players[seatNumber - 1].isAlive else { return }

        if currentPhase == .dayVoting || (currentPhase == .sheriffElection && isSheriffVote) {
            guard BoardRuleEngine.canSeatBeVoted(engine: self, seatNumber: seatNumber) else { return }
        }

        selectedTargetSeat = seatNumber
    }

    // MARK: - Role Status

    func isRoleAlive(roleId: RoleID) -> Bool {
        if roleId == .werewolf {
            return players.contains { $0.isAlive && isWolfRole($0.role) }
        }

        return players.contains { $0.isAlive && roleID(from: $0.role) == roleId }
    }

    // MARK: - Role Reveal

    private func startRoleRevealPhase() {
        currentPhase = .roleReveal
        revealedSeats.removeAll()

        for seat in 1...players.count where isBotSeat(seat) {
            revealedSeats.insert(seat)
        }

        syncNetworkSnapshots()
        completeRoleRevealIfPossible()
    }

    func submitLocalRoleRevealAcknowledgement() {
        guard currentPhase == .roleReveal else { return }

        if isJudgeSession {
            return
        }

        if isHost {
            if let seat = mySeatNumber {
                applyRoleRevealAcknowledgement(from: seat)
            }
        } else {
            guard let seat = mySeatNumber else { return }
            let intent = PlayerActionIntent(seatNumber: seat, kind: .acknowledgeRoleReveal, targetSeat: nil)
            sendActionIntent(intent)
        }
    }

    private func applyRoleRevealAcknowledgement(from seatNumber: Int) {
        revealedSeats.insert(seatNumber)
        syncNetworkSnapshots()
        completeRoleRevealIfPossible()
    }

    func judgeBeginNightAfterReveal() {
        guard currentPhase == .roleReveal else { return }
        beginNightAfterReveal()
    }

    private func completeRoleRevealIfPossible() {
        guard revealedSeats.count == players.count else { return }
        guard !isJudgeSession else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.beginNightAfterReveal()
        }
    }

    private func beginNightAfterReveal() {
        currentPhase = .nightPhase
        clearPerNightBoardState()
        syncNetworkSnapshots()
        nightManager.startNight(sequence: nightSequence)
    }

    // MARK: - Action Sending

    private func sendActionIntent(_ intent: PlayerActionIntent) {
        guard !isHost else { return }

        do {
            let data = try JSONEncoder().encode(intent)
            let payload = LycanSyncPayload(type: SyncMessageType.actionIntent.rawValue, data: data)
            multipeerManager.sendPayloadToAll(payload)
        } catch {
            print("[Engine] Action intent encoding failed: \(error)")
        }
    }

    func submitLocalNightAction(skip: Bool = false) {
        guard currentPhase == .nightPhase else { return }

        if isHost {
            guard let seat = mySeatNumber else { return }

            if skip {
                confirmNightAction(skip: true)
                return
            }

            if activeRoleAtNight == .seer || activeRoleAtNight == .spiritCaller {
                preparePrivateNightResult(for: seat, target: selectedTargetSeat)
                return
            }

            confirmNightAction(skip: false)
            return
        }

        guard let seat = mySeatNumber else { return }

        let intent = PlayerActionIntent(
            seatNumber: seat,
            kind: skip ? .skipNightAction : .confirmNightSelection,
            targetSeat: skip ? nil : selectedTargetSeat
        )

        sendActionIntent(intent)
    }

    func submitLocalPrivateResultAcknowledgement() {
        // IMPORTANT:
        // On clients, pendingNightAcknowledgementSeat is not synchronized from the host.
        // The UI is driven by localRequiresResultAcknowledgement, so this method must use
        // that flag instead of checking pendingNightAcknowledgementSeat.
        guard localRequiresResultAcknowledgement else { return }

        if isHost {
            guard let seat = mySeatNumber else { return }
            finalizePendingPrivateResultAcknowledgement(from: seat)
        } else {
            guard let seat = mySeatNumber else { return }

            let intent = PlayerActionIntent(
                seatNumber: seat,
                kind: .acknowledgePrivateResult,
                targetSeat: nil
            )

            print("[Engine] Sent acknowledgePrivateResult from seat \(seat)")
            localRequiresResultAcknowledgement = false
            sendActionIntent(intent)
        }
    }

    func submitLocalWitchElixir() {
        guard currentPhase == .nightPhase else { return }

        if isHost {
            witchUseElixir()
        } else {
            guard let seat = mySeatNumber else { return }
            let intent = PlayerActionIntent(seatNumber: seat, kind: .useElixir, targetSeat: nil)
            sendActionIntent(intent)
        }
    }

    func submitLocalWitchPoison() {
        guard currentPhase == .nightPhase else { return }

        if isHost {
            witchUsePoison()
        } else {
            guard let seat = mySeatNumber else { return }
            let intent = PlayerActionIntent(seatNumber: seat, kind: .usePoison, targetSeat: selectedTargetSeat)
            sendActionIntent(intent)
        }
    }

    func submitLocalVote(targetSeat: Int?) {
        let encodedTarget = targetSeat ?? 0

        if isHost {
            if let seat = mySeatNumber {
                castVoteFromSeat(seat, target: encodedTarget)
            }
        } else {
            guard let seat = mySeatNumber else { return }
            let intent = PlayerActionIntent(seatNumber: seat, kind: .castVote, targetSeat: encodedTarget)
            sendActionIntent(intent)
        }
    }

    func submitLocalSheriffIntent(run: Bool) {
        if isHost {
            if let seat = mySeatNumber {
                applySheriffIntent(from: seat, run: run)
            }
        } else {
            guard let seat = mySeatNumber else { return }
            let intent = PlayerActionIntent(
                seatNumber: seat,
                kind: run ? .sheriffOptIn : .sheriffOptOut,
                targetSeat: nil
            )
            sendActionIntent(intent)
        }
    }

    // MARK: - Judge Helpers

    func currentJudgeSheriffSignupSeat() -> Int? {
        aliveSeatNumbers().first { sheriffIntentResponses[$0] == nil }
    }

    func submitJudgeSequentialSheriffIntent(run: Bool) {
        guard let seat = currentJudgeSheriffSignupSeat() else { return }
        applySheriffIntent(from: seat, run: run)
    }

    func currentJudgeVotingSeat() -> Int? {
        currentPendingVoteSeats().first
    }

    func submitJudgeSequentialVote(targetSeat: Int?) {
        guard let seat = currentJudgeVotingSeat() else { return }
        castVoteFromSeat(seat, target: targetSeat ?? 0)
    }

    // MARK: - Host Action Handling

    private func handleActionIntent(from peerName: String, intent: PlayerActionIntent) {
        guard let expectedSeat = peerSeatMap[peerName], expectedSeat == intent.seatNumber else {
            print("[Engine] Rejected action from '\(peerName)' due to seat mismatch.")
            return
        }

        switch intent.kind {
        case .acknowledgeRoleReveal:
            applyRoleRevealAcknowledgement(from: intent.seatNumber)

        case .confirmNightSelection:
            handleNightActionIntent(seatNumber: intent.seatNumber, target: intent.targetSeat, skip: false)

        case .skipNightAction:
            handleNightActionIntent(seatNumber: intent.seatNumber, target: nil, skip: true)

        case .useElixir:
            handleWitchElixirIntent(from: intent.seatNumber)

        case .usePoison:
            handleWitchPoisonIntent(from: intent.seatNumber, target: intent.targetSeat)

        case .acknowledgePrivateResult:
            finalizePendingPrivateResultAcknowledgement(from: intent.seatNumber)

        case .castVote:
            castVoteFromSeat(intent.seatNumber, target: intent.targetSeat ?? 0)

        case .sheriffOptIn:
            applySheriffIntent(from: intent.seatNumber, run: true)

        case .sheriffOptOut:
            applySheriffIntent(from: intent.seatNumber, run: false)
        }
    }

    private func handleNightActionIntent(seatNumber: Int, target: Int?, skip: Bool) {
        guard currentPhase == .nightPhase else { return }
        guard canSeatActNow(seatNumber) else { return }

        if skip {
            confirmNightAction(skip: true)
            return
        }

        if activeRoleAtNight == .seer || activeRoleAtNight == .spiritCaller {
            preparePrivateNightResult(for: seatNumber, target: target)
            return
        }

        selectedTargetSeat = target
        confirmNightAction(skip: false)
    }

    private func preparePrivateNightResult(for seatNumber: Int, target: Int?) {
        guard let target else { return }
        guard let role = activeRoleAtNight else { return }
        guard let action = nightManager.getRoleAction(forId: role) else { return }
        guard action.isTargetValid(targetSeat: target, engine: self) else { return }

        if role == .seer {
            privateResultsBySeat[seatNumber] = checkSeerResult(target: target)
        } else if role == .spiritCaller {
            privateResultsBySeat[seatNumber] = checkSpiritCallerResult(target: target)
        }

        pendingNightAcknowledgementSeat = seatNumber
        pendingNightAcknowledgementTarget = target
        selectedTargetSeat = nil
        syncNetworkSnapshots()
    }

    private func finalizePendingPrivateResultAcknowledgement(from seatNumber: Int) {
        guard pendingNightAcknowledgementSeat == seatNumber else { return }

        let target = pendingNightAcknowledgementTarget

        pendingNightAcknowledgementSeat = nil
        pendingNightAcknowledgementTarget = nil
        privateResultsBySeat.removeValue(forKey: seatNumber)

        selectedTargetSeat = target
        confirmNightAction(skip: false)
    }

    private func handleWitchElixirIntent(from seatNumber: Int) {
        guard currentPhase == .nightPhase else { return }
        guard canSeatActNow(seatNumber) else { return }
        witchUseElixir()
    }

    private func handleWitchPoisonIntent(from seatNumber: Int, target: Int?) {
        guard currentPhase == .nightPhase else { return }
        guard canSeatActNow(seatNumber) else { return }
        selectedTargetSeat = target
        witchUsePoison()
    }

    // MARK: - Witch

    func witchUseElixir() {
        guard witchHasElixir, let victim = nightVictims.first else { return }
        guard BoardRuleEngine.canWitchSaveVictim(engine: self, victimSeat: victim) else {
            logAction("[Witch] Elixir use rejected by board rule.")
            return
        }

        nightVictims.removeAll { $0 == victim }
        witchHasElixir = false
        BoardRuleEngine.recordWitchSavedSeat(engine: self, seatNumber: victim)

        logAction("[Witch] used Elixir on Seat \(victim).")
        selectedTargetSeat = nil

        nightManager.processNextRole()
        syncNetworkSnapshots()
    }

    func witchUsePoison() {
        guard witchHasPoison, let target = selectedTargetSeat else { return }

        poisonedVictim = target
        witchHasPoison = false

        logAction("[Witch] used Poison on Seat \(target).")
        selectedTargetSeat = nil

        nightManager.processNextRole()
        syncNetworkSnapshots()
    }

    // MARK: - Night Checks

    func checkSeerResult(target seatNumber: Int) -> String {
        let index = seatNumber - 1
        guard index >= 0 && index < players.count else { return "Unknown" }

        let targetPlayer = players[index]
        return isWolfRole(targetPlayer.role) ? "Werewolf" : "Good"
    }

    func checkSpiritCallerResult(target seatNumber: Int) -> String {
        let index = seatNumber - 1
        guard index >= 0 && index < players.count else { return "Unknown" }
        return players[index].role?.rawValue ?? "Unknown"
    }

    func checkHunterGunStatus() -> Bool {
        guard let hunterIndex = players.firstIndex(where: { $0.role == .hunter }) else { return false }
        return poisonedVictim != (hunterIndex + 1)
    }

    func confirmNightAction(skip: Bool = false) {
        guard currentPhase == .nightPhase else { return }

        let target = skip ? nil : selectedTargetSeat

        guard let currentRoleId = activeRoleAtNight,
              let roleAction = nightManager.getRoleAction(forId: currentRoleId) else {
            selectedTargetSeat = nil
            nightManager.processNextRole()
            syncNetworkSnapshots()
            return
        }

        roleAction.executeAction(targetSeat: target, engine: self)
        selectedTargetSeat = nil
        nightManager.processNextRole()
        syncNetworkSnapshots()
    }

    // MARK: - Game Start

    func startGame() {
        currentPhase = .assigningRoles
        nightVictims.removeAll()
        poisonedVictim = nil
        publicCasualtySeats.removeAll()

        witchHasElixir = true
        witchHasPoison = true
        lastGuardedSeat = nil
        lastDreamedSeat = nil

        dayCount = 1
        winner = nil
        hunterCanShoot = true

        sheriffCandidateSeats = []
        sheriffIntentResponses.removeAll()
        publicSheriffRespondedSeats = []

        privateResultsBySeat.removeAll()
        pendingNightAcknowledgementSeat = nil
        pendingNightAcknowledgementTarget = nil

        selectedTargetSeat = nil
        speechOrder = []
        startingDiceSeat = nil
        isClockwise = true

        currentSpeakerIndex = 0
        currentSpeakerSeat = nil
        speakerEndsAt = nil

        voteLogLines.removeAll()
        submittedVoteSeats.removeAll()
        publicPendingVoteSeats = []
        publicRevealedIdiotSeats = []

        discussionEndsAt = nil
        sheriffSignupEndsAt = nil
        voteEndsAt = nil

        recentVoteAnnouncement = nil
        pendingVoteAnnouncements.removeAll()

        discussionWorkItem?.cancel()
        sheriffSignupWorkItem?.cancel()
        voteWorkItem?.cancel()
        voteAnnouncementWorkItem?.cancel()
        speakerWorkItem?.cancel()

        resetBoardRuleRuntime()

        guard let response = GrimoireManager.load(filename: "Boards", as: BoardResponse.self),
              let boardConfig = response.boards?.first(where: { $0.id == currentBoardId }) else {
            return
        }

        var roleDeck: [RoleType] = []

        if let boardRoles = boardConfig.roles {
            for role in boardRoles {
                let count = role.count ?? 1
                let roleType = RoleType(rawValue: role.name_en ?? "") ?? .villager
                for _ in 0..<count {
                    roleDeck.append(roleType)
                }
            }
        }

        roleDeck.shuffle()

        if currentBoardId == "board_12_treasure_thief" {
            BoardRuleEngine.assignTreasureBottomRoles(engine: self, fullDeck: roleDeck)
        }

        for index in 0..<players.count where index < roleDeck.count {
            players[index].role = roleDeck[index]
        }

        // DEBUG: Print the dealt role for each seat.
        for (index, player) in players.enumerated() {
            print("[Deal] Seat \(index + 1): \(player.role?.rawValue ?? "Unknown")")
        }

        nightSequence = boardConfig.nightSequence ?? []
        startRoleRevealPhase()
    }

    // MARK: - Night -> Day

    func processNightEnd() {
        if dayCount == 1 && players.count >= 9 {
            beginSheriffSignUp()
        } else {
            currentPhase = .casualtyAnnouncement
            announceCasualties()
        }
    }

    // MARK: - Sheriff Signup

    func beginSheriffSignUp() {
        currentPhase = .sheriffElection
        isSheriffVote = false
        sheriffCandidateSeats = []
        sheriffIntentResponses.removeAll()
        selectedTargetSeat = nil

        for seat in aliveSeatNumbers() where isBotSeat(seat) {
            sheriffIntentResponses[seat] = BotDecisionEngine.shouldRunForSheriff()
        }

        syncNetworkSnapshots()
        scheduleSheriffSignupTimeout()

        if sheriffIntentResponses.count == aliveSeatNumbers().count {
            finalizeSheriffSignUp()
        }
    }

    private func scheduleSheriffSignupTimeout() {
        sheriffSignupWorkItem?.cancel()
        sheriffSignupEndsAt = Date().addingTimeInterval(sheriffSignupVisibleSeconds)
        syncNetworkSnapshots()

        let totalSeconds = sheriffSignupVisibleSeconds + sheriffSignupGraceSeconds
        let workItem = DispatchWorkItem { [weak self] in
            self?.forceCompleteSheriffSignup()
        }

        sheriffSignupWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + totalSeconds, execute: workItem)
    }

    private func forceCompleteSheriffSignup() {
        for seat in aliveSeatNumbers() where sheriffIntentResponses[seat] == nil {
            sheriffIntentResponses[seat] = false
        }

        finalizeSheriffSignUp()
    }

    private func applySheriffIntent(from seatNumber: Int, run: Bool) {
        guard currentPhase == .sheriffElection else { return }
        guard !isSheriffVote else { return }
        guard aliveSeatNumbers().contains(seatNumber) else { return }

        sheriffIntentResponses[seatNumber] = run
        syncNetworkSnapshots()

        if sheriffIntentResponses.count == aliveSeatNumbers().count {
            finalizeSheriffSignUp()
        }
    }

    private func finalizeSheriffSignUp() {
        sheriffSignupWorkItem?.cancel()
        sheriffSignupEndsAt = nil

        let aliveSeats = aliveSeatNumbers()
        sheriffCandidateSeats = aliveSeats.filter { sheriffIntentResponses[$0] == true }

        if sheriffCandidateSeats.isEmpty, let fallback = aliveSeats.randomElement() {
            sheriffCandidateSeats = [fallback]
        }

        beginVoting(isSheriff: true, candidateSeats: sheriffCandidateSeats)
    }

    // MARK: - Speech Setup / Sequential Discussion

    func setSpeechStartingSeat(_ seatNumber: Int) {
        guard currentPhase == .daySpeechSetup else { return }
        guard aliveSeatNumbers().contains(seatNumber) else { return }

        startingDiceSeat = seatNumber
        syncNetworkSnapshots()
    }

    func setSpeechDirection(clockwise: Bool) {
        guard currentPhase == .daySpeechSetup else { return }
        isClockwise = clockwise
        syncNetworkSnapshots()
    }

    func beginDayDiscussionFromSetup() {
        guard currentPhase == .daySpeechSetup else { return }
        guard let startingDiceSeat else { return }

        generateSpeechOrder(startingSeat: startingDiceSeat, clockwise: isClockwise)
        beginSequentialSpeech()
    }

    func beginSequentialSpeech() {
        guard !speechOrder.isEmpty else { return }

        currentSpeakerIndex = 0
        startCurrentSpeaker()
    }

    private func startCurrentSpeaker() {
        guard currentSpeakerIndex >= 0 && currentSpeakerIndex < speechOrder.count else {
            endDayDiscussion()
            return
        }

        currentPhase = .dayDiscussion
        currentSpeakerSeat = speechOrder[currentSpeakerIndex]
        speakerEndsAt = Date().addingTimeInterval(speechSecondsPerPlayer)

        speakerWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.advanceToNextSpeaker()
        }
        speakerWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + speechSecondsPerPlayer, execute: workItem)

        syncNetworkSnapshots()
    }

    func advanceToNextSpeaker() {
        speakerWorkItem?.cancel()

        currentSpeakerIndex += 1
        if currentSpeakerIndex >= speechOrder.count {
            currentSpeakerSeat = nil
            speakerEndsAt = nil
            endDayDiscussion()
        } else {
            startCurrentSpeaker()
        }
    }

    func endCurrentSpeakerEarly() {
        advanceToNextSpeaker()
    }

    // MARK: - Voting

    func beginVoting(isSheriff: Bool, candidateSeats: [Int] = []) {
        self.isSheriffVote = isSheriff
        self.collectedVotes.removeAll()
        self.voteLogLines.removeAll()
        self.submittedVoteSeats.removeAll()
        self.selectedTargetSeat = nil

        let eligibleVoters = aliveSeatNumbers().filter {
            BoardRuleEngine.canSeatVote(engine: self, seatNumber: $0)
        }
        self.votingQueue = eligibleVoters

        if isSheriff {
            currentPhase = .sheriffElection
            sheriffCandidateSeats = candidateSeats
        } else {
            currentPhase = .dayVoting
        }

        autoResolveBotVotesIfNeeded()
        syncNetworkSnapshots()

        if votingQueue.isEmpty {
            resolveVoting()
        } else {
            scheduleVoteTimeout()
        }
    }

    private func scheduleVoteTimeout() {
        voteWorkItem?.cancel()
        voteEndsAt = Date().addingTimeInterval(voteVisibleSeconds)
        syncNetworkSnapshots()

        let totalSeconds = voteVisibleSeconds + voteGraceSeconds
        let workItem = DispatchWorkItem { [weak self] in
            self?.forceCompletePendingVotes()
        }

        voteWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + totalSeconds, execute: workItem)
    }

    private func forceCompletePendingVotes() {
        while let seat = votingQueue.first {
            recordVote(from: seat, target: 0)
        }
        syncNetworkSnapshots()
        resolveVoting()
    }

    private func castVoteFromSeat(_ seatNumber: Int, target: Int) {
        guard BoardRuleEngine.canSeatVote(engine: self, seatNumber: seatNumber) else { return }

        if target != 0 {
            guard BoardRuleEngine.canSeatBeVoted(engine: self, seatNumber: target) else { return }
        }

        recordVote(from: seatNumber, target: target)
        autoResolveBotVotesIfNeeded()
        syncNetworkSnapshots()

        if votingQueue.isEmpty {
            resolveVoting()
        }
    }

    private func recordVote(from seatNumber: Int, target: Int) {
        guard let index = votingQueue.firstIndex(of: seatNumber) else { return }

        votingQueue.remove(at: index)
        collectedVotes[seatNumber] = target
        submittedVoteSeats.insert(seatNumber)

        let line: String
        if target == 0 {
            line = "Seat \(seatNumber) abstained."
        } else {
            line = "Seat \(seatNumber) voted Seat \(target)."
        }

        voteLogLines.append(line)
        enqueueVoteAnnouncement(line)
        syncNetworkSnapshots()
    }

    private func autoResolveBotVotesIfNeeded() {
        while let botSeat = votingQueue.first(where: { isBotSeat($0) }) {
            let candidates: [Int]

            if isSheriffVote {
                candidates = sheriffCandidateSeats
            } else {
                candidates = aliveSeatNumbers().filter {
                    $0 != botSeat && BoardRuleEngine.canSeatBeVoted(engine: self, seatNumber: $0)
                }
            }

            let target = BotDecisionEngine.voteTarget(from: candidates, excluding: botSeat)
            recordVote(from: botSeat, target: target)
        }
    }

    private func resolveVoting() {
        voteWorkItem?.cancel()
        voteEndsAt = nil

        var tally: [Int: Int] = [:]

        for (voterSeat, target) in collectedVotes {
            if target == 0 { continue }
            tally[target, default: 0] += players[voterSeat - 1].isSheriff ? 15 : 10
        }

        if tally.isEmpty {
            if isSheriffVote {
                let fallback = sheriffCandidateSeats.randomElement()
                if let fallback {
                    setSheriff(to: fallback)
                }
                syncNetworkSnapshots()

                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self.currentPhase = .casualtyAnnouncement
                    self.announceCasualties()
                }
            } else {
                advanceToNextNight()
            }
            return
        }

        let maxScore = tally.values.max() ?? 0
        let topSeats = tally.compactMap { key, value in
            value == maxScore ? key : nil
        }

        guard let finalTarget = topSeats.randomElement() else {
            advanceToNextNight()
            return
        }

        if isSheriffVote {
            setSheriff(to: finalTarget)
            syncNetworkSnapshots()

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                self.currentPhase = .casualtyAnnouncement
                self.announceCasualties()
            }
        } else {
            if !BoardRuleEngine.handleExileTarget(engine: self, targetSeat: finalTarget) {
                if finalTarget > 0 && finalTarget <= players.count {
                    players[finalTarget - 1].isAlive = false
                    logAction("[Day Vote] Seat \(finalTarget) was exiled.")
                }
            }
            syncNetworkSnapshots()
            advanceToNextNight()
        }
    }

    private func setSheriff(to seatNumber: Int) {
        for index in 0..<players.count {
            players[index].isSheriff = false
        }

        guard seatNumber > 0 && seatNumber <= players.count else { return }
        players[seatNumber - 1].isSheriff = true
        logAction("[Sheriff] Seat \(seatNumber) became sheriff.")
    }

    // MARK: - Vote Announcement Queue

    private func enqueueVoteAnnouncement(_ text: String) {
        pendingVoteAnnouncements.append(text)
        showNextVoteAnnouncementIfNeeded()
    }

    private func showNextVoteAnnouncementIfNeeded() {
        guard recentVoteAnnouncement == nil else { return }
        guard !pendingVoteAnnouncements.isEmpty else { return }

        recentVoteAnnouncement = pendingVoteAnnouncements.removeFirst()
        syncNetworkSnapshots()

        voteAnnouncementWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.recentVoteAnnouncement = nil
            self?.syncNetworkSnapshots()
            self?.showNextVoteAnnouncementIfNeeded()
        }

        voteAnnouncementWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2, execute: workItem)
    }

    // MARK: - Casualties and Day Flow

    func announceCasualties() {
        BoardRuleEngine.applyPostNightSpecialRules(engine: self)

        var allVictims = Set(nightVictims)
        if let poisonedVictim {
            allVictims.insert(poisonedVictim)
        }

        publicCasualtySeats = Array(allVictims).sorted()

        for victimSeat in publicCasualtySeats where victimSeat > 0 && victimSeat <= players.count {
            players[victimSeat - 1].isAlive = false
        }

        syncNetworkSnapshots()
        checkWinCondition()

        if currentPhase != .gameOver {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                self.enterDaySpeechSetup()
            }
        }
    }

    private func enterDaySpeechSetup() {
        currentPhase = .daySpeechSetup
        selectedTargetSeat = nil
        startingDiceSeat = nil
        speechOrder = []
        currentSpeakerSeat = nil
        speakerEndsAt = nil
        syncNetworkSnapshots()
    }

    func generateSpeechOrder(startingSeat: Int, clockwise: Bool) {
        let total = players.count
        let aliveSeats = players.enumerated().compactMap { index, player in
            player.isAlive ? index + 1 : nil
        }

        var order: [Int] = []
        var current = startingSeat

        for _ in 0..<aliveSeats.count {
            while !aliveSeats.contains(current) {
                current = clockwise ? (current % total) + 1 : (current - 2 + total) % total + 1
            }
            order.append(current)
            current = clockwise ? (current % total) + 1 : (current - 2 + total) % total + 1
        }

        speechOrder = order
        syncNetworkSnapshots()
    }

    func endDiscussionEarly() {
        guard currentPhase == .dayDiscussion else { return }
        endDayDiscussion()
    }

    private func endDayDiscussion() {
        discussionWorkItem?.cancel()
        speakerWorkItem?.cancel()

        discussionEndsAt = nil
        speakerEndsAt = nil
        currentSpeakerSeat = nil

        BoardRuleEngine.applyPostDiscussionDeaths(engine: self)
        syncNetworkSnapshots()
        checkWinCondition()

        if currentPhase != .gameOver {
            beginVoting(isSheriff: false)
        }
    }

    // MARK: - Next Night

    private func advanceToNextNight() {
        checkWinCondition()

        if currentPhase != .gameOver {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                self.nightVictims.removeAll()
                self.poisonedVictim = nil
                self.publicCasualtySeats.removeAll()

                self.privateResultsBySeat.removeAll()
                self.pendingNightAcknowledgementSeat = nil
                self.pendingNightAcknowledgementTarget = nil

                self.selectedTargetSeat = nil

                self.voteLogLines.removeAll()
                self.submittedVoteSeats.removeAll()
                self.publicPendingVoteSeats = []

                self.currentSpeakerSeat = nil
                self.speakerEndsAt = nil

                self.dayCount += 1
                self.clearPerNightBoardState()
                self.currentPhase = .nightPhase
                self.syncNetworkSnapshots()
                self.nightManager.startNight(sequence: self.nightSequence)
            }
        }
    }

    // MARK: - Win Conditions

    private func checkWinCondition() {
        let aliveWolves = players.filter { $0.isAlive && isWolfRole($0.role) }
        let aliveVillagers = players.filter { $0.isAlive && $0.role == .villager }
        let aliveGods = players.filter {
            $0.isAlive &&
            $0.role != .villager &&
            !isWolfRole($0.role)
        }

        let aliveGoodTotal = aliveVillagers.count + aliveGods.count

        // Good faction wins if all wolves are dead.
        if aliveWolves.isEmpty {
            winner = "Good Faction Wins!"
            currentPhase = .gameOver
            syncNetworkSnapshots()
            return
        }

        // Special rule for the 4-player MVP board.
        // Wolves do not instantly win by killing the Seer.
        // They win only when they reach parity with the remaining good players.
        if currentBoardId == "board_4_mvp" {
            if aliveWolves.count >= aliveGoodTotal {
                winner = "Wolf Faction Wins!"
                currentPhase = .gameOver
                syncNetworkSnapshots()
            }
            return
        }

        // Default edge-win rule for the other standard boards.
        if aliveVillagers.isEmpty || aliveGods.isEmpty {
            winner = "Wolf Faction Wins!"
            currentPhase = .gameOver
            syncNetworkSnapshots()
        }
    }

    // MARK: - Logging

    func logAction(_ message: String) {
        actionLog.append(message)
        print(message)
    }

    // MARK: - Debug

    func debugFillPlayers() {
        let currentCount = players.count
        let currentBoard = availableBoards.first(where: { $0.id == currentBoardId })
        let targetCount = currentBoard?.playerCount ?? 4

        guard currentCount < targetCount else { return }

        let needed = targetCount - currentCount
        for index in 1...needed {
            let bot = Player(name: "Bot_\(index)")
            players.append(bot)
        }

        syncNetworkSnapshots()
    }
}
