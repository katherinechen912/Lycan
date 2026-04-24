import Foundation

// MARK: - Judge Mode Extension
// Provides a one-device local setup path for development, demonstration,
// and judge-operated sessions without MultipeerConnectivity.

extension GameEngine {

    /// Sets up a fully local game using the provided player names and board ID.
    /// This method does not assign roles; role assignment still happens in startGame().
    func setupJudgeGame(playerNames: [String], boardId: String) {
        // Stop networking first so the local session cannot collide with MPC.
        multipeerManager.stop()

        isHost = true
        currentBoardId = boardId
        roomCode = "LOCAL"
        isNavigatingToLobby = false

        // Judge device is not one of the player seats.
        localPlayerID = nil
        mySeatNumber = nil
        peerSeatMap.removeAll()

        // Reset runtime session state.
        currentPhase = .waitingForPlayers
        winner = nil
        selectedTargetSeat = nil

        nightVictims.removeAll()
        poisonedVictim = nil
        publicCasualtySeats.removeAll()

        witchHasElixir = true
        witchHasPoison = true
        lastGuardedSeat = nil
        lastDreamedSeat = nil
        hunterCanShoot = true

        dayCount = 1
        speechOrder.removeAll()
        startingDiceSeat = nil
        isClockwise = true

        votingQueue.removeAll()
        collectedVotes.removeAll()
        sheriffCandidateSeats.removeAll()
        sheriffIntentResponses.removeAll()
        isSheriffVote = false

        activeRoleAtNight = nil
        nightSequence.removeAll()
        actionLog.removeAll()

        revealedSeats.removeAll()
        privateResultsBySeat.removeAll()
        pendingNightAcknowledgementSeat = nil
        pendingNightAcknowledgementTarget = nil

        localPrivateRole = nil
        localPrivateMessage = nil
        localPrivateResult = nil
        localCanActNow = false
        localRoleRevealPending = false
        localRoleRevealComplete = false
        localWitchVictimSeat = nil
        localRequiresResultAcknowledgement = false

        discussionEndsAt = nil
        sheriffSignupEndsAt = nil
        voteEndsAt = nil
        recentVoteAnnouncement = nil

        discussionWorkItem?.cancel()
        sheriffSignupWorkItem?.cancel()
        voteWorkItem?.cancel()
        voteAnnouncementWorkItem?.cancel()

        resetBoardRuleRuntime()

        // Load board config so target count stays consistent with the selected board.
        if let response = GrimoireManager.load(filename: "Boards", as: BoardResponse.self),
           let board = response.boards?.first(where: { $0.id == boardId }) {
            targetPlayerCount = board.playerCount ?? playerNames.count
        } else {
            targetPlayerCount = playerNames.count
        }

        // Build local seats.
        players = playerNames.enumerated().map { index, rawName in
            let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalName = trimmed.isEmpty ? "Player \(index + 1)" : trimmed
            return Player(name: finalName, role: nil)
        }

        print("[Engine] Judge Mode: Created local session with \(players.count) seats on board '\(boardId)'.")
    }

    /// Fills any remaining seats up to the selected board's target player count.
    func judgeAutoFillSeats() {
        guard let response = GrimoireManager.load(filename: "Boards", as: BoardResponse.self),
              let board = response.boards?.first(where: { $0.id == currentBoardId }) else {
            return
        }

        let requiredCount = board.playerCount ?? players.count
        guard players.count < requiredCount else { return }

        for seat in (players.count + 1)...requiredCount {
            players.append(Player(name: "Player \(seat)", role: nil))
        }

        targetPlayerCount = requiredCount
        print("[Engine] Judge Mode: Auto-filled seats to \(players.count).")
    }

    /// Clears the current local judge room and returns the engine to an empty idle state.
    func judgeClearLocalRoom() {
        multipeerManager.stop()

        isHost = false
        roomCode = ""
        currentPhase = .waitingForPlayers

        players.removeAll()
        peerSeatMap.removeAll()

        localPlayerID = nil
        mySeatNumber = nil

        winner = nil
        selectedTargetSeat = nil

        nightVictims.removeAll()
        poisonedVictim = nil
        publicCasualtySeats.removeAll()

        sheriffCandidateSeats.removeAll()
        sheriffIntentResponses.removeAll()
        votingQueue.removeAll()
        collectedVotes.removeAll()

        speechOrder.removeAll()
        startingDiceSeat = nil
        discussionEndsAt = nil
        sheriffSignupEndsAt = nil
        voteEndsAt = nil

        localPrivateRole = nil
        localPrivateMessage = nil
        localPrivateResult = nil
        localCanActNow = false
        localRoleRevealPending = false
        localRoleRevealComplete = false
        localWitchVictimSeat = nil
        localRequiresResultAcknowledgement = false

        privateResultsBySeat.removeAll()
        pendingNightAcknowledgementSeat = nil
        pendingNightAcknowledgementTarget = nil

        recentVoteAnnouncement = nil
        actionLog.removeAll()

        discussionWorkItem?.cancel()
        sheriffSignupWorkItem?.cancel()
        voteWorkItem?.cancel()
        voteAnnouncementWorkItem?.cancel()

        resetBoardRuleRuntime()

        print("[Engine] Judge Mode: Local room cleared.")
    }
}
