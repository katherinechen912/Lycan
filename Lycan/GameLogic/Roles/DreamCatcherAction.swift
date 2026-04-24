import Foundation

// MARK: - Dream Catcher Action

struct DreamCatcherAction: RoleActionProtocol {
    let roleType: RoleType = .dreamCatcher

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        guard targetSeat > 0 && targetSeat <= engine.players.count else { return false }
        return engine.players[targetSeat - 1].isAlive
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        guard let targetSeat else {
            engine.logAction("[Dream Catcher] skipped sleepwalker selection.")
            return
        }

        guard isTargetValid(targetSeat: targetSeat, engine: engine) else {
            engine.logAction("[Dream Catcher] invalid target \(targetSeat).")
            return
        }

        engine.lastDreamedSeat = targetSeat
        engine.logAction("[Dream Catcher] selected Seat \(targetSeat) as sleepwalker.")
    }
}
