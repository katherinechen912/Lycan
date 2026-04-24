import Foundation

// MARK: - Idiot Action
// The Idiot does not perform an active night target selection.
// On boards where the Idiot appears in the night sequence, this step is only
// used as a passive identity confirmation step for judge flow and fake wake flow.

struct IdiotAction: RoleActionProtocol {
    let roleType: RoleType = .idiot

    func isTargetValid(targetSeat: Int, engine: GameEngine) -> Bool {
        // Idiot has no selectable target during the night.
        return false
    }

    func executeAction(targetSeat: Int?, engine: GameEngine) {
        engine.logAction("[Idiot] passive identity confirmation completed.")
    }
}
