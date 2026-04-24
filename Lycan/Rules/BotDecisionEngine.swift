import Foundation

enum BotDecisionEngine {

    static func shouldRunForSheriff() -> Bool {
        Bool.random()
    }

    static func voteTarget(from candidates: [Int], excluding excludedSeat: Int? = nil) -> Int {
        let filtered = candidates.filter { seat in
            guard let excludedSeat else { return true }
            return seat != excludedSeat
        }
        return filtered.randomElement() ?? 0
    }

    static func nightTarget(for role: RoleID, engine: GameEngine, actingSeat: Int) -> Int? {
        let aliveSeats = engine.players.enumerated().compactMap { index, player in
            player.isAlive ? index + 1 : nil
        }

        switch role {
        case .werewolf:
            let wolfSeats: Set<Int> = Set(
                engine.players.enumerated().compactMap { index, player in
                    guard player.isAlive else { return nil }
                    guard let role = player.role else { return nil }
                    let isWolf =
                        role == .werewolf ||
                        role == .whiteWolfKing ||
                        role == .wolfKing ||
                        role == .mechWolf
                    return isWolf ? index + 1 : nil
                }
            )

            return aliveSeats.filter { !wolfSeats.contains($0) }.randomElement()

        case .seer, .spiritCaller, .dreamCatcher, .treasureThief:
            return aliveSeats.filter { $0 != actingSeat }.randomElement()

        case .guardRole:
            return aliveSeats.filter {
                $0 != actingSeat && $0 != engine.lastGuardedSeat
            }.randomElement()

        default:
            return aliveSeats.filter { $0 != actingSeat }.randomElement()
        }
    }
}
