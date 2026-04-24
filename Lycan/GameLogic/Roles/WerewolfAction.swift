import Foundation

// MARK: - Werewolf Action
// Collective wolf kill action.

struct WerewolfAction: RoleActionProtocol {
    let roleType: RoleType = .werewolf

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        let target = engine.players[targetSeat - 1]
        guard target.isAlive else { return false }
        return !engine.isWolfRole(target.role)
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Werewolf] skipped the kill.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Werewolf] invalid target \(targetSeat).")
            return
        }

        if !engine.nightVictims.contains(targetSeat) {
            engine.nightVictims.append(targetSeat)
        }

        engine.logAction("[Werewolf] targeted Seat \(targetSeat).")
    }
}
