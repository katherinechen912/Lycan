import Foundation

// MARK: - Hunter Action
// This role does not choose a target during the night.
// It only confirms whether the gun is currently active.

struct HunterAction: RoleActionProtocol {
    let roleType: RoleType = .hunter

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        false
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        engine.hunterCanShoot = engine.checkHunterGunStatus()
        engine.logAction("[Hunter] gun status confirmed: \(engine.hunterCanShoot ? "ACTIVE" : "DISABLED").")
    }
}
