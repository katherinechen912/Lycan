import Foundation

enum BoardRuleEngine {

    // MARK: - Board Detection

    static func isTwelveIdiot(_ engine: GameEngine) -> Bool {
        engine.currentBoardId == "board_12_idiot"
    }

    static func isTwelveWhiteWolf(_ engine: GameEngine) -> Bool {
        engine.currentBoardId == "board_12_white_wolf"
    }

    static func isTwelveDream(_ engine: GameEngine) -> Bool {
        engine.currentBoardId == "board_12_wolfking_dream"
    }

    static func isTwelveMechWolf(_ engine: GameEngine) -> Bool {
        engine.currentBoardId == "board_12_mech_wolf"
    }

    static func isTwelveTreasure(_ engine: GameEngine) -> Bool {
        engine.currentBoardId == "board_12_treasure_thief"
    }

    static func isNineEdge(_ engine: GameEngine) -> Bool {
        engine.currentBoardId == "board_9_edge"
    }

    // MARK: - Effective Role Resolution

    static func effectiveRole(engine: GameEngine, seatNumber: Int) -> RoleType? {
        guard seatNumber > 0 && seatNumber <= engine.players.count else { return nil }

        let baseRole = engine.players[seatNumber - 1].role

        // During the Mech Wolf's own wake step, it must still behave as Mech Wolf.
        if baseRole == .mechWolf,
           engine.activeRoleAtNight == .mechWolf {
            return .mechWolf
        }

        // During the Treasure Thief's own wake step, it must still behave as Treasure Thief.
        if baseRole == .treasureThief,
           engine.activeRoleAtNight == .treasureThief {
            return .treasureThief
        }

        if baseRole == .mechWolf,
           let copied = engine.boardRuleRuntime.mechWolfCopiedRole {
            return copied
        }

        if baseRole == .treasureThief,
           let disguised = engine.boardRuleRuntime.treasureDisguisedRole {
            return disguised
        }

        return baseRole
    }

    static func effectiveRoleID(engine: GameEngine, seatNumber: Int) -> RoleID? {
        engine.roleID(from: effectiveRole(engine: engine, seatNumber: seatNumber))
    }

    // MARK: - Vote Rights

    static func canSeatVote(engine: GameEngine, seatNumber: Int) -> Bool {
        !engine.boardRuleRuntime.revealedIdiotSeats.contains(seatNumber)
    }

    static func canSeatBeVoted(engine: GameEngine, seatNumber: Int) -> Bool {
        !engine.boardRuleRuntime.revealedIdiotSeats.contains(seatNumber)
    }

    // MARK: - Idiot Exile Rule

    static func handleExileTarget(engine: GameEngine, targetSeat: Int) -> Bool {
        guard isTwelveIdiot(engine) else { return false }
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }

        let targetPlayer = engine.players[targetSeat - 1]
        guard targetPlayer.role == .idiot else { return false }

        var runtime = engine.boardRuleRuntime
        guard !runtime.revealedIdiotSeats.contains(targetSeat) else { return false }

        runtime.revealedIdiotSeats.insert(targetSeat)
        engine.boardRuleRuntime = runtime
        engine.logAction("[Idiot] Seat \(targetSeat) revealed and survived exile. Vote right removed.")
        return true
    }

    // MARK: - Witch Restrictions

    static func canWitchSaveVictim(engine: GameEngine, victimSeat: Int) -> Bool {
        guard engine.witchHasElixir else { return false }

        let witchSeat = engine.players.firstIndex(where: { $0.role == .witch }).map { $0 + 1 }

        if isNineEdge(engine) {
            if witchSeat == victimSeat {
                return engine.dayCount == 1
            }
            return true
        }

        if isTwelveIdiot(engine) || isTwelveWhiteWolf(engine) {
            if witchSeat == victimSeat {
                return false
            }
            return true
        }

        return true
    }

    // MARK: - Guard / Witch Tracking

    static func recordGuardedSeat(engine: GameEngine, seatNumber: Int?) {
        var runtime = engine.boardRuleRuntime
        runtime.guardedSeatTonight = seatNumber
        engine.boardRuleRuntime = runtime
    }

    static func recordWitchSavedSeat(engine: GameEngine, seatNumber: Int?) {
        var runtime = engine.boardRuleRuntime
        runtime.witchSavedSeatTonight = seatNumber
        engine.boardRuleRuntime = runtime
    }

    // MARK: - Dream Catcher Tracking

    static func recordSleepwalker(engine: GameEngine, seatNumber: Int?) {
        var runtime = engine.boardRuleRuntime
        runtime.previousSleepwalkerSeat = runtime.currentSleepwalkerSeat
        runtime.currentSleepwalkerSeat = seatNumber

        if let previous = runtime.previousSleepwalkerSeat,
           let current = runtime.currentSleepwalkerSeat,
           previous == current {
            runtime.forcedDreamDeathSeat = current
        }

        engine.boardRuleRuntime = runtime
    }

    // MARK: - Mech Wolf

    static func recordMechWolfCopiedRole(engine: GameEngine, copiedFromSeat: Int) {
        guard copiedFromSeat > 0 && copiedFromSeat <= engine.players.count else { return }

        let copiedRole = engine.players[copiedFromSeat - 1].role
        var runtime = engine.boardRuleRuntime
        runtime.mechWolfCopiedSeat = copiedFromSeat
        runtime.mechWolfCopiedRole = copiedRole
        engine.boardRuleRuntime = runtime
    }

    static func mechWolfCopiedRole(engine: GameEngine) -> RoleType? {
        engine.boardRuleRuntime.mechWolfCopiedRole
    }

    // MARK: - Treasure Thief

    static func assignTreasureBottomRoles(engine: GameEngine, fullDeck: [RoleType]) {
        guard isTwelveTreasure(engine) else { return }
        guard fullDeck.count >= engine.players.count + 3 else { return }

        var runtime = engine.boardRuleRuntime
        runtime.treasureBottomRoles = Array(fullDeck.suffix(3))
        engine.boardRuleRuntime = runtime
    }

    static func recordTreasureDisguise(engine: GameEngine, targetSeat: Int) {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return }

        let targetRole = effectiveRole(engine: engine, seatNumber: targetSeat)
        var runtime = engine.boardRuleRuntime
        runtime.treasureDisguiseTargetSeat = targetSeat
        runtime.treasureDisguisedRole = targetRole
        engine.boardRuleRuntime = runtime
    }

    static func treasureDisguisedRole(engine: GameEngine) -> RoleType? {
        engine.boardRuleRuntime.treasureDisguisedRole
    }

    // MARK: - Poisoner

    static func recordPoisonerTarget(engine: GameEngine, seatNumber: Int?) {
        var runtime = engine.boardRuleRuntime
        runtime.poisonerTargetSeatTonight = seatNumber
        engine.boardRuleRuntime = runtime
    }

    // MARK: - Post-Night Rules

    static func applyPostNightSpecialRules(engine: GameEngine) {
        var runtime = engine.boardRuleRuntime
        var victims = Set(engine.nightVictims)

        // White Wolf board: same guard + same save = death.
        if isTwelveWhiteWolf(engine),
           let guarded = runtime.guardedSeatTonight,
           let saved = runtime.witchSavedSeatTonight,
           guarded == saved {
            victims.insert(guarded)
        }

        // Dream board: sleepwalker is immune to all night damage.
        if isTwelveDream(engine), let sleepwalker = runtime.currentSleepwalkerSeat {
            victims.remove(sleepwalker)

            if engine.poisonedVictim == sleepwalker {
                engine.poisonedVictim = nil
            }

            if runtime.poisonerTargetSeatTonight == sleepwalker {
                runtime.poisonerTargetSeatTonight = nil
            }
        }

        // Dream board: repeated sleepwalker dies.
        if let forcedDeath = runtime.forcedDreamDeathSeat {
            victims.insert(forcedDeath)
        }

        // Dream board: if Dream Catcher dies at night, linked sleepwalker also dies.
        if isTwelveDream(engine),
           let dreamSeat = engine.players.firstIndex(where: { $0.role == .dreamCatcher }).map({ $0 + 1 }),
           victims.contains(dreamSeat),
           let linked = runtime.currentSleepwalkerSeat {
            victims.insert(linked)
        }

        // Treasure board: first night is always peaceful.
        if isTwelveTreasure(engine),
           engine.dayCount == 1,
           !runtime.treasureBoardFirstNightPeaceApplied {
            victims.removeAll()
            engine.poisonedVictim = nil
            runtime.poisonerTargetSeatTonight = nil
            runtime.treasureBoardFirstNightPeaceApplied = true
        }

        // Poisoner night target becomes a casualty.
        if let poisonerTarget = runtime.poisonerTargetSeatTonight {
            victims.insert(poisonerTarget)
        }

        // Masked Man does not die immediately at night; delay to next day flow.
        if let maskedSeat = engine.players.firstIndex(where: { $0.role == .maskedMan }).map({ $0 + 1 }),
           victims.contains(maskedSeat) {
            victims.remove(maskedSeat)
            runtime.maskedManDelayedDeathSeat = maskedSeat
            engine.logAction("[Masked Man] Seat \(maskedSeat) delayed death until after discussion.")
        }

        engine.boardRuleRuntime = runtime
        engine.nightVictims = Array(victims).sorted()
    }

    // MARK: - Post-Discussion Rules

    static func applyPostDiscussionDeaths(engine: GameEngine) {
        var runtime = engine.boardRuleRuntime

        if let maskedSeat = runtime.maskedManDelayedDeathSeat,
           maskedSeat > 0,
           maskedSeat <= engine.players.count,
           engine.players[maskedSeat - 1].isAlive {
            engine.players[maskedSeat - 1].isAlive = false
            engine.logAction("[Masked Man] Seat \(maskedSeat) died after the discussion phase.")
            runtime.maskedManDelayedDeathSeat = nil
        }

        engine.boardRuleRuntime = runtime
    }
}
