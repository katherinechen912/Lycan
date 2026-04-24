import Foundation

// MARK: - Board Special Rules
// This file is the single source of truth for:
// - revealed idiot helper
// - pending special shot helper
// - White Wolf King explosion
// - Wolf King final shot

extension GameEngine {

    // MARK: - Shared Judge Helpers

    /// Returns the currently revealed Idiot seats.
    func currentRevealedIdiotSeats() -> [Int] {
        Array(boardRuleRuntime.revealedIdiotSeats).sorted()
    }

    /// Returns whether a pending special shot panel should be shown.
    var hasPendingSpecialShot: Bool {
        boardRuleRuntime.pendingSpecialShotSeat != nil
    }

    /// Returns the display name for the pending special shot source.
    func pendingSpecialShotRoleName() -> String {
        switch boardRuleRuntime.pendingSpecialShotRole {
        case .wolfKing:
            return "Wolf King Final Shot"
        default:
            return "Special Shot"
        }
    }

    // MARK: - White Wolf King Explosion

    /// Returns whether the White Wolf King can self-destruct during daytime.
    func canTriggerWhiteWolfExplosion() -> Bool {
        guard currentBoardId == "board_12_white_wolf" else { return false }
        guard currentPhase == .dayDiscussion else { return false }
        guard !boardRuleRuntime.whiteWolfHasExploded else { return false }

        return players.contains { $0.isAlive && $0.role == .whiteWolfKing }
    }

    /// Resolves the White Wolf King's daytime self-destruction.
    /// Both the White Wolf King and the chosen target die immediately.
    func triggerWhiteWolfExplosion(targetSeat: Int) {
        guard canTriggerWhiteWolfExplosion() else { return }
        guard targetSeat > 0 && targetSeat <= players.count else { return }
        guard players[targetSeat - 1].isAlive else { return }

        guard let whiteWolfSeat = players.firstIndex(where: {
            $0.isAlive && $0.role == .whiteWolfKing
        }).map({ $0 + 1 }) else {
            return
        }

        guard targetSeat != whiteWolfSeat else { return }

        players[whiteWolfSeat - 1].isAlive = false
        players[targetSeat - 1].isAlive = false

        var runtime = boardRuleRuntime
        runtime.whiteWolfHasExploded = true
        boardRuleRuntime = runtime

        logAction("[White Wolf King] Seat \(whiteWolfSeat) exploded and killed Seat \(targetSeat).")
        syncNetworkSnapshots()
        evaluateWinnerAfterSpecialAction()

        if currentPhase != .gameOver {
            startNextNightFromSpecialAction()
        }
    }

    // MARK: - Wolf King Final Shot

    /// Prepares the Wolf King's final shot state if the Wolf King has just died.
    /// Returns true when a special-shot state is created.
    func prepareSpecialDeathShotIfNeeded(
        fromDeadSeats deadSeats: [Int],
        source: PendingSpecialShotSource
    ) -> Bool {
        guard currentBoardId == "board_12_wolfking_dream" else { return false }

        guard let wolfKingSeat = players.enumerated().first(where: {
            $0.element.role == .wolfKing
        }).map({ $0.offset + 1 }) else {
            return false
        }

        guard deadSeats.contains(wolfKingSeat) else { return false }

        var runtime = boardRuleRuntime
        runtime.pendingSpecialShotSeat = wolfKingSeat
        runtime.pendingSpecialShotRole = .wolfKing
        runtime.pendingSpecialShotSource = source
        boardRuleRuntime = runtime

        logAction("[Wolf King] Seat \(wolfKingSeat) can take a final shot.")
        return true
    }

    /// Resolves the pending special shot target selection.
    func resolvePendingSpecialShot(targetSeat: Int) {
        var runtime = boardRuleRuntime

        guard let shooterSeat = runtime.pendingSpecialShotSeat else { return }
        guard runtime.pendingSpecialShotRole == .wolfKing else { return }

        guard targetSeat > 0 && targetSeat <= players.count else { return }
        guard targetSeat != shooterSeat else { return }
        guard players[targetSeat - 1].isAlive else { return }

        players[targetSeat - 1].isAlive = false
        logAction("[Wolf King] Seat \(shooterSeat) shot Seat \(targetSeat).")

        let source = runtime.pendingSpecialShotSource
        runtime.pendingSpecialShotSeat = nil
        runtime.pendingSpecialShotRole = nil
        runtime.pendingSpecialShotSource = nil
        boardRuleRuntime = runtime

        syncNetworkSnapshots()
        evaluateWinnerAfterSpecialAction()

        guard currentPhase != .gameOver else { return }

        switch source {
        case .afterCasualty:
            currentPhase = .daySpeechSetup
            startingDiceSeat = nil
            speechOrder = []
            syncNetworkSnapshots()

        case .afterExile, .afterExplosion:
            startNextNightFromSpecialAction()

        case .none:
            break
        }
    }

    // MARK: - Internal Progression Helpers

    /// Starts the next night after a special daytime death action resolves.
    private func startNextNightFromSpecialAction() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.nightVictims.removeAll()
            self.poisonedVictim = nil
            self.publicCasualtySeats.removeAll()
            self.privateResultsBySeat.removeAll()
            self.pendingNightAcknowledgementSeat = nil
            self.pendingNightAcknowledgementTarget = nil
            self.selectedTargetSeat = nil
            self.dayCount += 1
            self.clearPerNightBoardState()
            self.currentPhase = .nightPhase
            self.syncNetworkSnapshots()
            self.nightManager.startNight(sequence: self.nightSequence)
        }
    }

    /// Re-checks win conditions after a special death action.
    private func evaluateWinnerAfterSpecialAction() {
        let aliveWolves = players.filter { $0.isAlive && isWolfRole($0.role) }
        let aliveVillagers = players.filter { $0.isAlive && $0.role == .villager }
        let aliveGods = players.filter {
            $0.isAlive &&
            $0.role != .villager &&
            !isWolfRole($0.role)
        }

        let aliveGoodTotal = aliveVillagers.count + aliveGods.count

        if aliveWolves.isEmpty {
            winner = "Good Faction Wins!"
            currentPhase = .gameOver
            syncNetworkSnapshots()
            return
        }

        if currentBoardId == "board_4_mvp" {
            if aliveWolves.count >= aliveGoodTotal {
                winner = "Wolf Faction Wins!"
                currentPhase = .gameOver
                syncNetworkSnapshots()
            }
            return
        }

        if aliveVillagers.isEmpty || aliveGods.isEmpty {
            winner = "Wolf Faction Wins!"
            currentPhase = .gameOver
            syncNetworkSnapshots()
        }
    }
}
