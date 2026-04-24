import Foundation

// MARK: - Mech Wolf Action
// The actual copied-role storage is handled by BoardRuleEngine before executeAction()
// is called from GameEngine.confirmNightAction().

struct MechWolfAction: RoleActionProtocol {
    let roleType: RoleType = .mechWolf

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Mech Wolf] skipped role copy.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Mech Wolf] invalid copy target \(targetSeat).")
            return
        }

        engine.logAction("[Mech Wolf] copied from Seat \(targetSeat).")
    }
}
