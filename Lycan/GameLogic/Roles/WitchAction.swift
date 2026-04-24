import Foundation

// MARK: - Witch Action
// Manual witch interaction is primarily handled directly by GameEngine via:
// - witchUseElixir()
// - witchUsePoison()
// This action file mainly supports skip handling and bot fallback poison behavior.

struct WitchAction: RoleActionProtocol {
    let roleType: RoleType = .witch

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Witch] skipped action.")
            return
        }

        guard engine.witchHasPoison else {
            engine.logAction("[Witch] has no poison available.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Witch] invalid poison target \(targetSeat).")
            return
        }

        engine.poisonedVictim = targetSeat
        engine.witchHasPoison = false
        engine.logAction("[Witch] poisoned Seat \(targetSeat).")
    }
}
