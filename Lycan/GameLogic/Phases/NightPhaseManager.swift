import Foundation

final class NightPhaseManager {
    unowned let engine: GameEngine

    private var actionQueue: [NightStep] = []
    private(set) var currentStep: NightStep? = nil

    private let roleRegistry: [RoleID: RoleActionProtocol] = [
        .werewolf: WerewolfAction(),
        .seer: SeerAction(),
        .witch: WitchAction(),
        .guardRole: GuardAction(),
        .dreamCatcher: DreamCatcherAction(),
        .mechWolf: MechWolfAction(),
        .treasureThief: TreasureThiefAction(),
        .hunter: HunterAction(),
        .spiritCaller: SpiritCallerAction(),
        .idiot: IdiotAction()
    ]

    init(engine: GameEngine) {
        self.engine = engine
    }

    func getRoleAction(forId id: RoleID) -> RoleActionProtocol? {
        roleRegistry[id]
    }

    func startNight(sequence: [NightStep]) {
        engine.logAction("--- Night \(engine.dayCount) Begins ---")

        actionQueue.removeAll()
        currentStep = nil

        for step in sequence {
            if step.timing == .firstNightOnly && engine.dayCount > 1 {
                continue
            }
            actionQueue.append(step)
        }

        processNextRole()
    }

    func confirmAction(for roleAction: RoleActionProtocol, targetSeat: Int?) {
        if let targetSeat {
            guard roleAction.isTargetValid(targetSeat: targetSeat, engine: engine) else {
                engine.logAction("Error: Invalid target for \(roleAction.roleType.rawValue).")
                return
            }
        }

        roleAction.executeAction(targetSeat: targetSeat, engine: engine)
        engine.selectedTargetSeat = nil
        processNextRole()
    }

    func processNextRole() {
        guard !actionQueue.isEmpty else {
            endNight()
            return
        }

        let step = actionQueue.removeFirst()
        currentStep = step
        engine.activeRoleAtNight = step.actorId
        engine.syncNetworkSnapshots()

        let isAlive = engine.isRoleAlive(roleId: step.actorId)

        if isAlive {
            if shouldAutoRunForBots(roleId: step.actorId) {
                engine.logAction("System: [\(step.actorId.rawValue.uppercased())] is controlled by bots. Auto-running...")
                runBotActionIfNeeded(for: step)

                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                    self?.engine.selectedTargetSeat = nil
                    self?.processNextRole()
                }
                return
            }

            engine.logAction("System: Waking up [\(step.actorId.rawValue.uppercased())]...")

            if step.actionKey == "confirm_gun_status",
               let action = getRoleAction(forId: step.actorId) {
                action.executeAction(targetSeat: nil, engine: engine)
                engine.syncNetworkSnapshots()
            }

        } else {
            if step.fakeWakePolicy == .never {
                engine.logAction("System: [\(step.actorId.rawValue)] is dead & fake wake disabled. Skipping.")
                processNextRole()
            } else {
                engine.logAction("System: [\(step.actorId.rawValue)] is dead. Simulating fake wake-up...")
                engine.syncNetworkSnapshots()

                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    self?.engine.selectedTargetSeat = nil
                    self?.processNextRole()
                }
            }
        }
    }

    private func shouldAutoRunForBots(roleId: RoleID) -> Bool {
        let relevantSeats: [Int]

        if roleId == .werewolf {
            relevantSeats = engine.players.enumerated().compactMap { index, player in
                guard player.isAlive else { return nil }
                guard let role = player.role else { return nil }

                let isWolf =
                    role == .werewolf ||
                    role == .whiteWolfKing ||
                    role == .wolfKing ||
                    role == .mechWolf

                return isWolf ? index + 1 : nil
            }
        } else {
            relevantSeats = engine.players.enumerated().compactMap { index, player in
                guard player.isAlive else { return nil }
                return engine.roleID(from: player.role) == roleId ? index + 1 : nil
            }
        }

        guard !relevantSeats.isEmpty else { return false }
        return relevantSeats.allSatisfy { engine.isBotSeat($0) }
    }

    private func runBotActionIfNeeded(for step: NightStep) {
        if step.actionKey == "confirm_gun_status",
           let action = getRoleAction(forId: step.actorId) {
            action.executeAction(targetSeat: nil, engine: engine)
            engine.syncNetworkSnapshots()
            return
        }

        guard let action = getRoleAction(forId: step.actorId) else { return }

        let actingSeat: Int
        if step.actorId == .werewolf {
            actingSeat = (engine.players.enumerated().first { _, player in
                guard player.isAlive, let role = player.role else { return false }
                return role == .werewolf || role == .whiteWolfKing || role == .wolfKing || role == .mechWolf
            }?.offset ?? 0) + 1

            let target = BotDecisionEngine.nightTarget(for: .werewolf, engine: engine, actingSeat: actingSeat)
            action.executeAction(targetSeat: target, engine: engine)
            engine.syncNetworkSnapshots()
            return
        }

        actingSeat = (engine.players.enumerated().first { _, player in
            guard player.isAlive else { return false }
            return engine.roleID(from: player.role) == step.actorId
        }?.offset ?? 0) + 1

        let target = BotDecisionEngine.nightTarget(for: step.actorId, engine: engine, actingSeat: actingSeat)
        action.executeAction(targetSeat: target, engine: engine)
        engine.syncNetworkSnapshots()
    }

    private func endNight() {
        currentStep = nil
        engine.activeRoleAtNight = nil
        engine.logAction("--- Night \(engine.dayCount) Ends ---")
        engine.syncNetworkSnapshots()
        engine.processNightEnd()
    }
}
