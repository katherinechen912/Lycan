import Foundation

enum PendingSpecialShotSource {
    case afterCasualty
    case afterExile
    case afterExplosion
}

struct BoardRuleRuntime {
    // MARK: - Idiot
    var revealedIdiotSeats: Set<Int> = []

    // MARK: - Guard / Witch
    var guardedSeatTonight: Int? = nil
    var witchSavedSeatTonight: Int? = nil

    // MARK: - Dream Catcher
    var currentSleepwalkerSeat: Int? = nil
    var previousSleepwalkerSeat: Int? = nil
    var forcedDreamDeathSeat: Int? = nil

    // MARK: - White Wolf / Wolf King
    var whiteWolfHasExploded: Bool = false
    var pendingSpecialShotSeat: Int? = nil
    var pendingSpecialShotRole: RoleType? = nil
    var pendingSpecialShotSource: PendingSpecialShotSource? = nil

    // MARK: - Mech Wolf
    var mechWolfCopiedSeat: Int? = nil
    var mechWolfCopiedRole: RoleType? = nil

    // MARK: - Treasure Thief
    var treasureBottomRoles: [RoleType] = []
    var treasureDisguiseTargetSeat: Int? = nil
    var treasureDisguisedRole: RoleType? = nil

    // MARK: - Poisoner
    var poisonerTargetSeatTonight: Int? = nil

    // MARK: - Masked Man
    var maskedManDelayedDeathSeat: Int? = nil

    // MARK: - Treasure Board
    var treasureBoardFirstNightPeaceApplied: Bool = false
}

enum BoardRuleStore {
    static var storage: [ObjectIdentifier: BoardRuleRuntime] = [:]
}

extension GameEngine {
    var boardRuleRuntime: BoardRuleRuntime {
        get {
            let key = ObjectIdentifier(self)
            return BoardRuleStore.storage[key] ?? BoardRuleRuntime()
        }
        set {
            let key = ObjectIdentifier(self)
            BoardRuleStore.storage[key] = newValue
        }
    }

    func resetBoardRuleRuntime() {
        boardRuleRuntime = BoardRuleRuntime()
    }

    func clearPerNightBoardState() {
        var runtime = boardRuleRuntime
        runtime.guardedSeatTonight = nil
        runtime.witchSavedSeatTonight = nil
        runtime.forcedDreamDeathSeat = nil
        runtime.poisonerTargetSeatTonight = nil
        boardRuleRuntime = runtime
    }
}
