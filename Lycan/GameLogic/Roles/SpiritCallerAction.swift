import Foundation

// MARK: - Spirit Caller Action
// Spirit Caller uses the same target validation pattern as Seer,
// but the returned result is different.
// The exact identity result text is prepared inside GameEngine
// through checkSpiritCallerResult(target:).
//
// This action object only validates the target and records that
// the investigation step has been performed.

struct SpiritCallerAction: RoleActionProtocol {
    let roleType: RoleType = .spiritCaller

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Spirit Caller] skipped investigation.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Spirit Caller] invalid target \(targetSeat).")
            return
        }

        engine.logAction("[Spirit Caller] investigated Seat \(targetSeat).")
    }
}
