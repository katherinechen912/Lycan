import Foundation

// MARK: - Seer Action
// Seer and Spirit Caller both use the same target validation flow.
// The actual result text is prepared inside GameEngine.

struct SeerAction: RoleActionProtocol {
    let roleType: RoleType = .seer

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Seer-like Role] skipped investigation.")
            return
        }

        engine.logAction("[Seer-like Role] investigated Seat \(targetSeat).")
    }
}
