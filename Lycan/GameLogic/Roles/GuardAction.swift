import Foundation

// MARK: - Guard Action

struct GuardAction: RoleActionProtocol {
    let roleType: RoleType = .guardRole

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        guard engine.players[targetSeat - 1].isAlive else { return false }
        return engine.lastGuardedSeat != targetSeat
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Guard] skipped protection.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Guard] invalid protect target \(targetSeat).")
            return
        }

        engine.lastGuardedSeat = targetSeat
        engine.logAction("[Guard] protected Seat \(targetSeat).")
    }
}
