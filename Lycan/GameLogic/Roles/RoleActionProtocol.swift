import Foundation

// MARK: - Role Action Protocol
// Defines one executable night-role behavior used by NightPhaseManager.

protocol RoleActionProtocol {
    var roleType: RoleType { get }

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool
    func executeAction(targetSeat: Int?, engine: GameEngine)
}
