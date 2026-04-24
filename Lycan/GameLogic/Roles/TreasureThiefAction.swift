import Foundation

// MARK: - Treasure Thief Action
// The runtime disguise state is handled by BoardRuleEngine before executeAction().

struct TreasureThiefAction: RoleActionProtocol {
    let roleType: RoleType = .treasureThief

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Treasure Thief] skipped disguise selection.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Treasure Thief] invalid target \(targetSeat).")
            return
        }

        engine.logAction("[Treasure Thief] disguised using Seat \(targetSeat).")
    }
}
