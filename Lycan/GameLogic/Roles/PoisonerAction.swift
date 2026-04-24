import Foundation

// MARK: - Poisoner Action

struct PoisonerAction: RoleActionProtocol {
    let roleType: RoleType = .poisoner

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Poisoner] skipped poison action.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Poisoner] invalid poison target \(targetSeat).")
            return
        }

        engine.poisonedVictim = targetSeat
        engine.logAction("[Poisoner] poisoned Seat \(targetSeat).")
    }
}
