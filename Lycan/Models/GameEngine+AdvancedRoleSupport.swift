import Foundation

// MARK: - Advanced Role Support
// This file only contains helpers related to effective role resolution
// and judge-only visibility helpers.
// Do not place board special rule resolution here.

extension GameEngine {

    /// Returns the effective runtime role for a seat.
    /// This may differ from the originally dealt role on boards such as
    /// Mech Wolf or Treasure Thief.
    func effectiveRole(at seatNumber: Int) -> RoleType? {
        BoardRuleEngine.effectiveRole(engine: self, seatNumber: seatNumber)
    }

    /// Returns the effective runtime RoleID for a seat.
    func effectiveRoleID(at seatNumber: Int) -> RoleID? {
        BoardRuleEngine.effectiveRoleID(engine: self, seatNumber: seatNumber)
    }

    /// Returns judge-visible bottom roles for the Treasure Thief board.
    func judgeVisibleBottomRoles() -> [String] {
        boardRuleRuntime.treasureBottomRoles.map { $0.rawValue }
    }
}
