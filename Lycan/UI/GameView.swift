import SwiftUI
import Observation
import Combine

// MARK: - Main Game View
// This view supports:
// - private-player mode
// - judge mode
// - night actions
// - sheriff flow
// - discussion and voting
// - special shot handling
// - theme switching
// - automatic judge narration

struct GameView: View {
    @Bindable var engine: GameEngine
    @Bindable var appState: AppState

    @State private var isGodMode = true
    @State private var judgeInvestigationResult: String? = nil
    @State private var hasAppeared = false
    @State private var showDiceSheet = false
    @State private var now = Date()

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    private var aliveSpeechSeats: [Int] {
        engine.players.enumerated().compactMap { index, player in
            player.isAlive ? (index + 1) : nil
        }
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                phaseHeader
                    .padding(.top, 10)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        mainContent
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 24)
                }

                debugConsole
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            guard !hasAppeared else { return }
            hasAppeared = true
            speakCurrentContext(force: true)
        }
        .sheet(isPresented: $showDiceSheet) {
            DiceView(maxSides: aliveSpeechSeats.count) { result in
                guard !aliveSpeechSeats.isEmpty else { return }
                let index = max(0, min(result - 1, aliveSpeechSeats.count - 1))
                let seat = aliveSpeechSeats[index]
                engine.setSpeechStartingSeat(seat)
            }
        }
        .onReceive(timer) { _ in
            now = Date()
        }
        .onChange(of: engine.currentPhase) { _, _ in
            if engine.currentPhase != .nightPhase {
                judgeInvestigationResult = nil
            }
            speakCurrentContext(force: true)
        }
        .onChange(of: engine.activeRoleAtNight) { _, _ in
            speakCurrentContext(force: true)
        }
        .onChange(of: appState.language) { _, _ in
            speakCurrentContext(force: true)
        }
        .onChange(of: appState.isVoiceEnabled) { _, newValue in
            JudgeSpeechManager.shared.isEnabled = newValue
            if !newValue {
                JudgeSpeechManager.shared.stopSpeaking()
            } else {
                speakCurrentContext(force: true)
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(engine.roomCode.isEmpty ? "SESSION" : engine.roomCode)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.textSecondary)
                    .tracking(2)

                Text(dayTitleText)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(palette.textPrimary)
            }

            Spacer()

            HStack(spacing: 10) {
                topActionButton(
                    systemName: "paintpalette.fill",
                    active: true,
                    action: cycleTheme
                )

                topActionButton(
                    systemName: appState.isVoiceEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill",
                    active: appState.isVoiceEnabled,
                    action: toggleVoice
                )

                topActionButton(
                    systemName: isGodMode ? "eye.fill" : "eye.slash.fill",
                    active: isGodMode,
                    action: {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                            isGodMode.toggle()
                        }
                    }
                )
            }
        }
    }

    private var dayTitleText: String {
        appState.localized("DAY \(engine.dayCount)", "第 \(engine.dayCount) 天")
    }

    private func topActionButton(systemName: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(active ? palette.primary.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                    )
                    .frame(width: 42, height: 42)

                Image(systemName: systemName)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(active ? palette.primary : palette.textSecondary)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Phase Header

    private var phaseHeader: some View {
        VStack(spacing: 10) {
            Text(phaseTitle)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(palette.primary)
                .tracking(4)

            RoundedRectangle(cornerRadius: 999)
                .fill(
                    LinearGradient(
                        colors: [
                            palette.primary.opacity(0.0),
                            palette.primary.opacity(0.9),
                            palette.primary.opacity(0.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 170, height: 2)
        }
    }

    private var phaseTitle: String {
        switch engine.currentPhase {
        case .roleReveal:
            return appState.localized("ROLE REVEAL", "身份揭示")
        case .nightPhase:
            return appState.localized("NIGHT PHASE", "夜晚阶段")
        case .casualtyAnnouncement:
            return appState.localized("CASUALTY ANNOUNCEMENT", "死亡公布")
        case .sheriffElection:
            return engine.isSheriffVote
                ? appState.localized("SHERIFF VOTE", "警长投票")
                : appState.localized("SHERIFF ELECTION", "上警阶段")
        case .daySpeechSetup:
            return appState.localized("SPEECH SETUP", "发言设置")
        case .dayDiscussion:
            return appState.localized("DAY DISCUSSION", "白天讨论")
        case .dayVoting:
            return appState.localized("EXILE VOTE", "放逐投票")
        case .gameOver:
            return appState.localized("GAME OVER", "游戏结束")
        default:
            return engine.currentPhase.rawValue.uppercased()
        }
    }

    // MARK: - Main Content

    @ViewBuilder
    private var mainContent: some View {
        if engine.hasPendingSpecialShot {
            specialShotPanel
        } else {
            switch engine.currentPhase {
            case .roleReveal:
                roleRevealPanel

            case .nightPhase:
                nightPhasePanel

            case .casualtyAnnouncement:
                casualtyPanel

            case .sheriffElection:
                sheriffPanel

            case .daySpeechSetup:
                speechSetupPanel

            case .dayDiscussion:
                dayDiscussionPanel

            case .dayVoting:
                votingPanel(title: appState.localized("EXILE VOTE", "放逐投票"), sheriffOnly: false)

            case .gameOver:
                gameOverPanel

            default:
                fallbackPanel
            }
        }
    }

    // MARK: - Role Reveal

    private var roleRevealPanel: some View {
        VStack(spacing: 18) {
            if engine.isJudgeSession {
                infoCard(
                    title: appState.localized("Judge Mode", "法官模式"),
                    message: appState.localized(
                        "All role cards have been dealt locally. Review the seats if needed, then begin the night.",
                        "所有身份已在本地发放。若需要可查看各座位身份，然后进入夜晚。"
                    )
                )

                seatGrid(showRoles: true, allowSelection: false)

                if !engine.judgeVisibleBottomRoles().isEmpty {
                    judgeBottomRolesCard
                }

                Button(action: {
                    engine.judgeBeginNightAfterReveal()
                }) {
                    primaryButtonLabel(appState.localized("BEGIN NIGHT", "开始夜晚"))
                }

            } else if engine.localRoleRevealPending, let role = engine.localPrivateRole {
                RoleRevealCard(
                    roleName: localizedRoleName(role),
                    roleDescription: localizedRoleDescription(role),
                    accentColor: palette.primary,
                    secondaryAccent: palette.accent
                )

                Button(action: {
                    engine.submitLocalRoleRevealAcknowledgement()
                }) {
                    primaryButtonLabel(appState.localized("I HAVE MEMORIZED MY ROLE", "我已记住身份"))
                }

            } else {
                infoCard(
                    title: appState.localized("Waiting", "等待中"),
                    message: appState.localized(
                        "Waiting for all players to finish reviewing their role cards.",
                        "正在等待所有玩家完成身份查看。"
                    )
                )

                seatGrid(showRoles: isGodMode, allowSelection: false)
            }
        }
    }

    // MARK: - Night Phase

    private var nightPhasePanel: some View {
        VStack(spacing: 18) {
            nightHeroHeader

            if let script = engine.currentJudgeScript(language: appState.language) {
                infoBanner(script)
            }

            if engine.isJudgeSession {
                judgeNightPanel
            } else if engine.localRequiresResultAcknowledgement {
                privateNightResultPanel
            } else if engine.localCanActNow {
                privateNightActionPanel
            } else {
                waitingNightPanel
            }
        }
    }

    private var nightHeroHeader: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(palette.primary.opacity(0.14))
                    .frame(width: 96, height: 96)
                    .blur(radius: 6)

                Circle()
                    .stroke(palette.primary.opacity(0.45), lineWidth: 1.2)
                    .frame(width: 78, height: 78)

                Image(systemName: activeRoleIconName)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(palette.primary)
            }

            Text(engine.activeRoleDisplayName(language: appState.language))
                .font(.system(size: 34, weight: .black, design: .serif))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
        }
    }

    private var activeRoleIconName: String {
        switch engine.activeRoleAtNight {
        case .werewolf, .whiteWolfKing, .wolfKing, .mechWolf:
            return "pawprint.fill"
        case .seer, .spiritCaller:
            return "eye.fill"
        case .witch:
            return "flask.fill"
        case .hunter:
            return "scope"
        case .guardRole:
            return "shield.fill"
        case .dreamCatcher:
            return "moon.stars.fill"
        case .treasureThief:
            return "sparkles"
        case .poisoner:
            return "drop.fill"
        case .idiot:
            return "face.smiling.inverse"
        default:
            return "circle.hexagongrid.fill"
        }
    }

    @ViewBuilder
    private var judgeNightPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: isGodMode, allowSelection: judgeCanSelectTargets)

            if !engine.judgeVisibleBottomRoles().isEmpty {
                judgeBottomRolesCard
            }

            if let delayedSeat = engine.boardRuleRuntime.maskedManDelayedDeathSeat {
                infoBanner(
                    appState.localized(
                        "Masked Man delayed death is pending for Seat \(delayedSeat).",
                        "蒙面人延迟死亡待结算：\(delayedSeat) 号。"
                    )
                )
            }

            if let result = judgeInvestigationResult {
                resultCard(result)

                Button(action: {
                    judgeInvestigationResult = nil
                    engine.confirmNightAction(skip: false)
                }) {
                    primaryButtonLabel(appState.localized("ACKNOWLEDGE & CLOSE EYES", "确认并闭眼"))
                }
            } else {
                judgeNightButtons
            }
        }
    }

    private var judgeCanSelectTargets: Bool {
        guard let role = engine.activeRoleAtNight else { return false }

        switch role {
        case .hunter, .idiot:
            return false
        default:
            return true
        }
    }

    @ViewBuilder
    private var judgeNightButtons: some View {
        if engine.activeRoleAtNight == .witch {
            judgeWitchButtons
        } else if engine.activeRoleAtNight == .hunter {
            judgeHunterButtons
        } else if engine.activeRoleAtNight == .seer || engine.activeRoleAtNight == .spiritCaller {
            judgeInvestigatorButtons
        } else if engine.activeRoleAtNight == .idiot {
            judgePassiveConfirmButtons
        } else {
            judgeGeneralNightButtons
        }
    }

    private var judgeWitchButtons: some View {
        VStack(spacing: 12) {
            if let victim = engine.nightVictims.first {
                infoBanner(appState.localized("Tonight's attacked seat: \(victim)", "今晚被击杀的座位：\(victim) 号"))
            } else {
                infoBanner(appState.localized("No attacked player is currently visible.", "当前没有显示被击杀玩家。"))
            }

            Button(action: {
                engine.witchUseElixir()
            }) {
                primaryButtonLabel(
                    engine.witchHasElixir
                    ? appState.localized("USE ELIXIR", "使用解药")
                    : appState.localized("ELIXIR ALREADY USED", "解药已使用")
                )
            }
            .disabled(!engine.witchHasElixir || engine.nightVictims.first == nil)

            Button(action: {
                engine.witchUsePoison()
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A SEAT TO POISON", "选择要毒杀的座位")
                    : appState.localized("USE POISON ON SEAT \(engine.selectedTargetSeat!)", "对 \(engine.selectedTargetSeat!) 号使用毒药")
                )
            }
            .disabled(!engine.witchHasPoison || engine.selectedTargetSeat == nil)

            Button(action: {
                engine.confirmNightAction(skip: true)
            }) {
                secondaryButtonLabel(appState.localized("SKIP / CLOSE EYES", "跳过 / 闭眼"))
            }
        }
    }

    private var judgeHunterButtons: some View {
        VStack(spacing: 16) {
            hunterStatusCard

            Button(action: {
                engine.confirmNightAction(skip: true)
            }) {
                primaryButtonLabel(appState.localized("CLOSE EYES & CONTINUE", "闭眼并继续"))
            }
        }
    }

    private var judgeInvestigatorButtons: some View {
        VStack(spacing: 12) {
            Button(action: {
                guard let target = engine.selectedTargetSeat else { return }

                if engine.activeRoleAtNight == .spiritCaller {
                    judgeInvestigationResult = engine.checkSpiritCallerResult(target: target)
                } else {
                    judgeInvestigationResult = engine.checkSeerResult(target: target)
                }
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A TARGET", "选择目标")
                    : appState.localized("INVESTIGATE SEAT \(engine.selectedTargetSeat!)", "查验 \(engine.selectedTargetSeat!) 号")
                )
            }
            .disabled(engine.selectedTargetSeat == nil)

            Button(action: {
                engine.confirmNightAction(skip: true)
            }) {
                secondaryButtonLabel(appState.localized("SKIP ACTION", "跳过行动"))
            }
        }
    }

    private var judgePassiveConfirmButtons: some View {
        VStack(spacing: 12) {
            infoBanner(
                appState.localized(
                    "This role only performs passive identity confirmation.",
                    "该角色只进行被动身份确认。"
                )
            )

            Button(action: {
                engine.confirmNightAction(skip: true)
            }) {
                primaryButtonLabel(appState.localized("CONFIRM & CONTINUE", "确认并继续"))
            }
        }
    }

    private var judgeGeneralNightButtons: some View {
        VStack(spacing: 12) {
            Button(action: {
                engine.confirmNightAction(skip: false)
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A TARGET", "选择目标")
                    : appState.localized("CONFIRM SEAT \(engine.selectedTargetSeat!)", "确认 \(engine.selectedTargetSeat!) 号")
                )
            }
            .disabled(engine.selectedTargetSeat == nil)

            Button(action: {
                engine.confirmNightAction(skip: true)
            }) {
                secondaryButtonLabel(appState.localized("SKIP / EMPTY ACTION", "跳过 / 空过"))
            }
        }
    }

    private var privateNightResultPanel: some View {
        VStack(spacing: 16) {
            if let result = engine.localPrivateResult {
                resultCard(result)
            }

            Button(action: {
                engine.submitLocalPrivateResultAcknowledgement()
            }) {
                primaryButtonLabel(appState.localized("ACKNOWLEDGE & CLOSE EYES", "确认并闭眼"))
            }
        }
    }

    @ViewBuilder
    private var privateNightActionPanel: some View {
        if engine.localPrivateRole == .witch {
            privateWitchPanel
        } else if engine.localPrivateRole == .hunter {
            privateHunterPanel
        } else if engine.localPrivateRole == .seer || engine.localPrivateRole == .spiritCaller {
            privateInvestigatorPanel
        } else {
            privateGeneralNightPanel
        }
    }

    private var waitingNightPanel: some View {
        VStack(spacing: 16) {
            infoCard(
                title: appState.localized("Waiting", "等待中"),
                message: engine.localPrivateMessage ?? appState.localized("Close your eyes and wait.", "请闭眼等待。")
            )

            seatGrid(showRoles: false, allowSelection: false)
        }
    }

    private var privateWitchPanel: some View {
        VStack(spacing: 16) {
            if let victim = engine.localWitchVictimSeat {
                infoBanner(appState.localized("Tonight's attacked seat: \(victim)", "今晚被击杀的座位：\(victim) 号"))
            } else {
                infoBanner(appState.localized("No attacked player is currently visible.", "当前没有显示被击杀玩家。"))
            }

            seatGrid(showRoles: false, allowSelection: true)

            Button(action: {
                engine.submitLocalWitchElixir()
            }) {
                primaryButtonLabel(
                    engine.witchHasElixir
                    ? appState.localized("USE ELIXIR", "使用解药")
                    : appState.localized("ELIXIR ALREADY USED", "解药已使用")
                )
            }
            .disabled(!engine.witchHasElixir || engine.localWitchVictimSeat == nil)

            Button(action: {
                engine.submitLocalWitchPoison()
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A SEAT TO POISON", "选择要毒杀的座位")
                    : appState.localized("USE POISON ON SEAT \(engine.selectedTargetSeat!)", "对 \(engine.selectedTargetSeat!) 号使用毒药")
                )
            }
            .disabled(!engine.witchHasPoison || engine.selectedTargetSeat == nil)

            Button(action: {
                engine.submitLocalNightAction(skip: true)
            }) {
                secondaryButtonLabel(appState.localized("SKIP / CLOSE EYES", "跳过 / 闭眼"))
            }
        }
    }

    private var privateHunterPanel: some View {
        VStack(spacing: 16) {
            hunterStatusCard

            Button(action: {
                engine.submitLocalNightAction(skip: true)
            }) {
                primaryButtonLabel(appState.localized("CLOSE EYES & CONTINUE", "闭眼并继续"))
            }
        }
    }

    private var privateInvestigatorPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: false, allowSelection: true)

            Button(action: {
                engine.submitLocalNightAction(skip: false)
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A TARGET", "选择目标")
                    : appState.localized("INVESTIGATE SEAT \(engine.selectedTargetSeat!)", "查验 \(engine.selectedTargetSeat!) 号")
                )
            }
            .disabled(engine.selectedTargetSeat == nil)

            Button(action: {
                engine.submitLocalNightAction(skip: true)
            }) {
                secondaryButtonLabel(appState.localized("SKIP ACTION", "跳过行动"))
            }
        }
    }

    private var privateGeneralNightPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: false, allowSelection: true)

            Button(action: {
                engine.submitLocalNightAction(skip: false)
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A TARGET", "选择目标")
                    : appState.localized("CONFIRM SEAT \(engine.selectedTargetSeat!)", "确认 \(engine.selectedTargetSeat!) 号")
                )
            }
            .disabled(engine.selectedTargetSeat == nil)

            Button(action: {
                engine.submitLocalNightAction(skip: true)
            }) {
                secondaryButtonLabel(appState.localized("SKIP / EMPTY ACTION", "跳过 / 空过"))
            }
        }
    }

    private var hunterStatusCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(engine.hunterCanShoot ? palette.success.opacity(0.36) : palette.danger.opacity(0.36), lineWidth: 1.1)
                )

            VStack(spacing: 12) {
                Image(systemName: engine.hunterCanShoot ? "checkmark.shield.fill" : "xmark.shield.fill")
                    .font(.system(size: 46))
                    .foregroundColor(engine.hunterCanShoot ? palette.success : palette.danger)

                Text(
                    engine.hunterCanShoot
                    ? appState.localized("GUN ACTIVE", "可以开枪")
                    : appState.localized("GUN DISABLED", "无法开枪")
                )
                .font(.headline)
                .foregroundColor(engine.hunterCanShoot ? palette.success : palette.danger)
            }
            .padding(.vertical, 16)
        }
        .frame(height: 146)
    }

    // MARK: - Special Shot

    private var specialShotPanel: some View {
        VStack(spacing: 18) {
            infoCard(
                title: engine.pendingSpecialShotRoleName(),
                message: appState.localized(
                    "Select a target for the special death shot.",
                    "请选择特殊死亡一枪的目标。"
                )
            )

            seatGrid(showRoles: isGodMode, allowSelection: true)

            Button(action: {
                guard let target = engine.selectedTargetSeat else { return }
                engine.resolvePendingSpecialShot(targetSeat: target)
            }) {
                primaryButtonLabel(
                    engine.selectedTargetSeat == nil
                    ? appState.localized("SELECT A TARGET", "选择目标")
                    : appState.localized("CONFIRM SHOT ON SEAT \(engine.selectedTargetSeat!)", "确认击杀 \(engine.selectedTargetSeat!) 号")
                )
            }
            .disabled(engine.selectedTargetSeat == nil)
        }
    }

    // MARK: - Casualty Announcement

    private var casualtyPanel: some View {
        VStack(spacing: 18) {
            if engine.publicCasualtySeats.isEmpty {
                infoCard(
                    title: appState.localized("Peaceful Night", "平安夜"),
                    message: appState.localized(
                        "No public casualties were produced tonight.",
                        "今晚没有公开死亡。"
                    )
                )
            } else {
                infoCard(
                    title: appState.localized("Night Casualties", "夜间结果"),
                    message: appState.localized(
                        "Seats eliminated tonight: \(engine.publicCasualtySeats.map(String.init).joined(separator: ", "))",
                        "今晚出局座位：\(engine.publicCasualtySeats.map(String.init).joined(separator: "、"))"
                    )
                )
            }

            seatGrid(showRoles: isGodMode, allowSelection: false)

            if let delayedSeat = engine.boardRuleRuntime.maskedManDelayedDeathSeat {
                infoBanner(
                    appState.localized(
                        "Masked Man delayed death is pending for Seat \(delayedSeat).",
                        "蒙面人延迟死亡待结算：\(delayedSeat) 号。"
                    )
                )
            }
        }
    }

    // MARK: - Sheriff Election

    @ViewBuilder
    private var sheriffPanel: some View {
        if engine.isSheriffVote {
            votingPanel(title: appState.localized("SHERIFF VOTE", "警长投票"), sheriffOnly: true)
        } else {
            sheriffSignupPanel
        }
    }

    private var sheriffSignupPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: isGodMode, allowSelection: false)

            infoCard(
                title: appState.localized("Sheriff Election", "上警阶段"),
                message: appState.localized(
                    "Choose whether to run for Sheriff.",
                    "请选择是否上警。"
                )
            )

            if engine.isJudgeSession {
                if let seat = engine.currentJudgeSheriffSignupSeat() {
                    infoBanner(appState.localized("Current sheriff response seat: \(seat)", "当前响应上警的座位：\(seat) 号"))

                    HStack(spacing: 12) {
                        Button(action: {
                            engine.submitJudgeSequentialSheriffIntent(run: true)
                        }) {
                            primaryButtonLabel(appState.localized("RUN", "上警"))
                        }

                        Button(action: {
                            engine.submitJudgeSequentialSheriffIntent(run: false)
                        }) {
                            secondaryButtonLabel(appState.localized("DO NOT RUN", "不上警"))
                        }
                    }
                } else {
                    infoBanner(appState.localized("All sheriff responses have been collected.", "所有上警响应已收集。"))
                }
            } else {
                Button(action: {
                    engine.submitLocalSheriffIntent(run: true)
                }) {
                    primaryButtonLabel(appState.localized("RUN FOR SHERIFF", "我要上警"))
                }

                Button(action: {
                    engine.submitLocalSheriffIntent(run: false)
                }) {
                    secondaryButtonLabel(appState.localized("DO NOT RUN", "不上警"))
                }
            }
        }
    }

    // MARK: - Speech Setup

    private var speechSetupPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: isGodMode, allowSelection: false)

            infoCard(
                title: appState.localized("Speech Setup", "发言准备"),
                message: appState.localized(
                    "Roll the dice to determine the starting speaker, then choose the direction.",
                    "掷骰决定起始发言位，然后选择发言方向。"
                )
            )

            if let seat = engine.startingDiceSeat {
                infoBanner(appState.localized("Starting seat: \(seat)", "起始发言位：\(seat) 号"))
            } else {
                infoBanner(appState.localized("No starting seat selected yet.", "尚未选择起始发言位。"))
            }

            if !engine.judgeVisibleBottomRoles().isEmpty {
                judgeBottomRolesCard
            }

            if engine.isHost || engine.isJudgeSession {
                Button(action: {
                    showDiceSheet = true
                }) {
                    primaryButtonLabel(appState.localized("ROLL DICE", "掷骰"))
                }

                HStack(spacing: 12) {
                    Button(action: {
                        engine.setSpeechDirection(clockwise: true)
                    }) {
                        toggleButtonLabel(appState.localized("CLOCKWISE", "顺时针"), active: engine.isClockwise)
                    }

                    Button(action: {
                        engine.setSpeechDirection(clockwise: false)
                    }) {
                        toggleButtonLabel(appState.localized("COUNTERCLOCKWISE", "逆时针"), active: !engine.isClockwise)
                    }
                }

                Button(action: {
                    engine.beginDayDiscussionFromSetup()
                }) {
                    primaryButtonLabel(appState.localized("BEGIN DISCUSSION", "开始讨论"))
                }
                .disabled(engine.startingDiceSeat == nil)
            } else {
                infoBanner(appState.localized("Waiting for the host to set the speaking order.", "等待房主设置发言顺序。"))
            }
        }
    }

    // MARK: - Day Discussion

    private var dayDiscussionPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: isGodMode, allowSelection: false)

            if !engine.speechOrder.isEmpty {
                infoCard(
                    title: appState.localized("Speech Order", "发言顺序"),
                    message: engine.speechOrder.map(String.init).joined(separator: " → ")
                )
            }

            if let currentSeat = engine.currentSpeakerSeat {
                infoBanner(
                    appState.localized(
                        "Current speaker: \(currentSeat)",
                        "当前发言座位：\(currentSeat) 号"
                    )
                )
            }

            infoBanner(
                appState.localized(
                    "Current speech ends in: \(remainingSeconds(until: engine.speakerEndsAt))s",
                    "当前发言剩余时间：\(remainingSeconds(until: engine.speakerEndsAt)) 秒"
                )
            )

            if !engine.currentRevealedIdiotSeats().isEmpty {
                infoBanner(
                    appState.localized(
                        "Revealed Idiot seats: \(engine.currentRevealedIdiotSeats().map(String.init).joined(separator: ", "))",
                        "已翻牌白痴：\(engine.currentRevealedIdiotSeats().map(String.init).joined(separator: "、"))"
                    )
                )
            }

            if let delayedSeat = engine.boardRuleRuntime.maskedManDelayedDeathSeat {
                infoBanner(
                    appState.localized(
                        "Masked Man delayed death is pending for Seat \(delayedSeat).",
                        "蒙面人延迟死亡待结算：\(delayedSeat) 号。"
                    )
                )
            }

            if engine.isHost && engine.canTriggerWhiteWolfExplosion() {
                infoCard(
                    title: appState.localized("White Wolf King", "白狼王"),
                    message: appState.localized(
                        "The White Wolf King can self-destruct during daytime. Select a target if needed.",
                        "白狼王可在白天自爆。若需要，请选择带走的目标。"
                    )
                )

                seatGrid(showRoles: isGodMode, allowSelection: true)

                Button(action: {
                    guard let target = engine.selectedTargetSeat else { return }
                    engine.triggerWhiteWolfExplosion(targetSeat: target)
                }) {
                    primaryButtonLabel(
                        engine.selectedTargetSeat == nil
                        ? appState.localized("SELECT EXPLOSION TARGET", "选择自爆目标")
                        : appState.localized("WHITE WOLF EXPLODE ON SEAT \(engine.selectedTargetSeat!)", "白狼王带走 \(engine.selectedTargetSeat!) 号")
                    )
                }
                .disabled(engine.selectedTargetSeat == nil)
            }

            if engine.isHost || engine.isJudgeSession {
                Button(action: {
                    engine.endCurrentSpeakerEarly()
                }) {
                    secondaryButtonLabel(appState.localized("END CURRENT SPEECH", "结束当前发言"))
                }
            }
        }
    }

    // MARK: - Voting

    private func votingPanel(title: String, sheriffOnly: Bool) -> some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: false, allowSelection: true, sheriffOnly: sheriffOnly)

            if !engine.currentRevealedIdiotSeats().isEmpty {
                infoBanner(
                    appState.localized(
                        "Revealed Idiot seats cannot be voted.",
                        "已翻牌白痴不能被投票。"
                    )
                )
            }

            if engine.isJudgeSession {
                if let votingSeat = engine.currentJudgeVotingSeat() {
                    infoBanner(appState.localized("Current voting seat: \(votingSeat)", "当前投票座位：\(votingSeat) 号"))
                } else {
                    infoBanner(appState.localized("All votes have been submitted.", "所有投票已提交。"))
                }

                Button(action: {
                    engine.submitJudgeSequentialVote(targetSeat: engine.selectedTargetSeat)
                }) {
                    primaryButtonLabel(
                        engine.selectedTargetSeat == nil
                        ? appState.localized("SELECT A TARGET", "选择目标")
                        : voteButtonText(title: title, target: engine.selectedTargetSeat!)
                    )
                }
                .disabled(engine.selectedTargetSeat == nil)

                Button(action: {
                    engine.submitJudgeSequentialVote(targetSeat: nil)
                }) {
                    secondaryButtonLabel(appState.localized("ABSTAIN", "弃票"))
                }

            } else {
                Button(action: {
                    engine.submitLocalVote(targetSeat: engine.selectedTargetSeat)
                }) {
                    primaryButtonLabel(
                        engine.selectedTargetSeat == nil
                        ? appState.localized("SELECT A TARGET", "选择目标")
                        : voteButtonText(title: title, target: engine.selectedTargetSeat!)
                    )
                }
                .disabled(engine.selectedTargetSeat == nil)

                Button(action: {
                    engine.submitLocalVote(targetSeat: nil)
                }) {
                    secondaryButtonLabel(appState.localized("ABSTAIN", "弃票"))
                }
            }

            infoBanner(
                appState.localized(
                    "Vote ends in: \(remainingSeconds(until: engine.voteEndsAt))s",
                    "投票剩余时间：\(remainingSeconds(until: engine.voteEndsAt)) 秒"
                )
            )

            if let announcement = engine.recentVoteAnnouncement {
                infoBanner(announcement)
            }
        }
    }

    // MARK: - Game Over

    private var gameOverPanel: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 30)

            Text(engine.winner ?? appState.localized("GAME OVER", "游戏结束"))
                .font(.system(size: 38, weight: .black, design: .serif))
                .foregroundColor(palette.primary)
                .multilineTextAlignment(.center)

            seatGrid(showRoles: true, allowSelection: false)

            if !engine.judgeVisibleBottomRoles().isEmpty {
                judgeBottomRolesCard
            }

            Spacer(minLength: 30)
        }
    }

    // MARK: - Fallback

    private var fallbackPanel: some View {
        VStack(spacing: 16) {
            seatGrid(showRoles: isGodMode, allowSelection: false)

            infoCard(
                title: appState.localized("Phase", "阶段"),
                message: engine.currentPhase.rawValue
            )
        }
    }

    // MARK: - Shared UI

    private func seatGrid(showRoles: Bool, allowSelection: Bool, sheriffOnly: Bool = false) -> some View {
        let totalSeats = max(engine.players.count, 1)
        let leftColumnCount = Int(ceil(Double(totalSeats) / 2.0))

        return HStack(alignment: .top, spacing: 28) {
            VStack(spacing: 16) {
                ForEach(1...leftColumnCount, id: \.self) { seat in
                    seatCell(
                        seatNumber: seat,
                        showRoles: showRoles,
                        allowSelection: allowSelection,
                        sheriffOnly: sheriffOnly
                    )
                }
            }

            if totalSeats > leftColumnCount {
                VStack(spacing: 16) {
                    ForEach((leftColumnCount + 1)...totalSeats, id: \.self) { seat in
                        seatCell(
                            seatNumber: seat,
                            showRoles: showRoles,
                            allowSelection: allowSelection,
                            sheriffOnly: sheriffOnly
                        )
                    }
                }
            }
        }
    }

    private func seatCell(seatNumber: Int, showRoles: Bool, allowSelection: Bool, sheriffOnly: Bool) -> some View {
        let selectable = isSeatSelectable(seatNumber: seatNumber, allowSelection: allowSelection, sheriffOnly: sheriffOnly)

        return SeatNode(
            number: seatNumber,
            engine: engine,
            isGodMode: showRoles,
            accentColor: palette.primary,
            secondaryAccent: palette.accent,
            allowSelection: selectable
        )
    }

    private func isSeatSelectable(seatNumber: Int, allowSelection: Bool, sheriffOnly: Bool) -> Bool {
        guard allowSelection else { return false }
        guard seatNumber > 0 && seatNumber <= engine.players.count else { return false }
        guard engine.players[seatNumber - 1].isAlive else { return false }

        if engine.currentPhase == .nightPhase,
           engine.activeRoleAtNight == .guardRole,
           engine.lastGuardedSeat == seatNumber {
            return false
        }

        if sheriffOnly {
            return engine.sheriffCandidateSeats.contains(seatNumber)
        }

        if engine.currentPhase == .dayVoting || (engine.currentPhase == .sheriffElection && engine.isSheriffVote) {
            return BoardRuleEngine.canSeatBeVoted(engine: engine, seatNumber: seatNumber)
        }

        return true
    }

    private func infoCard(title: String, message: String) -> some View {
        VStack(spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(palette.primary)
                .tracking(2)

            Text(message)
                .font(.system(size: 16, weight: .medium))
                .foregroundColor(palette.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(cardBackground)
    }

    private func infoBanner(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .medium))
            .foregroundColor(palette.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .padding(.horizontal, 14)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(palette.panelStroke, lineWidth: 1)
                    )
            )
    }

    private func resultCard(_ result: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(resultColor(result).opacity(0.34), lineWidth: 1.2)
                )

            Text(result)
                .font(.system(size: 38, weight: .black, design: .serif))
                .foregroundColor(resultColor(result))
                .padding(.vertical, 22)
        }
        .frame(height: 126)
    }

    private var judgeBottomRolesCard: some View {
        let bottomRoles = engine.judgeVisibleBottomRoles()

        return VStack(spacing: 10) {
            Text(appState.localized("TREASURE THIEF BOTTOM ROLES", "盗宝大师底牌"))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .tracking(2)
                .foregroundColor(palette.primary)

            ForEach(bottomRoles, id: \.self) { roleName in
                Text(roleName)
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                    .padding(.vertical, 7)
                    .frame(maxWidth: .infinity)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 22)
            .fill(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(palette.panelStroke, lineWidth: 1)
            )
    }

    private func primaryButtonLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 18, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(
                LinearGradient(
                    colors: [palette.primary, palette.secondary],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(18)
            .shadow(color: palette.primary.opacity(0.28), radius: 16, y: 8)
    }

    private func secondaryButtonLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 18, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.white.opacity(0.10), lineWidth: 1)
            )
            .cornerRadius(18)
    }

    private func toggleButtonLabel(_ text: String, active: Bool) -> some View {
        Text(text)
            .font(.system(size: 16, weight: .black))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(active ? palette.primary.opacity(0.84) : Color.white.opacity(0.08))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(active ? palette.primary.opacity(0.34) : Color.white.opacity(0.08), lineWidth: 1)
            )
            .cornerRadius(16)
    }

    private func voteButtonText(title: String, target: Int) -> String {
        if title == appState.localized("SHERIFF VOTE", "警长投票") {
            return appState.localized("VOTE SHERIFF SEAT \(target)", "投给 \(target) 号警长票")
        } else {
            return appState.localized("VOTE OUT SEAT \(target)", "投给 \(target) 号放逐票")
        }
    }

    private func remainingSeconds(until deadline: Date?) -> Int {
        guard let deadline else { return 0 }
        return max(0, Int(ceil(deadline.timeIntervalSince(now))))
    }

    private func resultColor(_ result: String) -> Color {
        let lower = result.lowercased()
        if lower.contains("wolf") || lower.contains("狼人") {
            return palette.danger
        } else {
            return palette.success
        }
    }

    // MARK: - Localized Role Text

    private func localizedRoleName(_ role: RoleType) -> String {
        switch role {
        case .werewolf: return appState.localized("Werewolf", "狼人")
        case .seer: return appState.localized("Seer", "预言家")
        case .witch: return appState.localized("Witch", "女巫")
        case .hunter: return appState.localized("Hunter", "猎人")
        case .villager: return appState.localized("Villager", "平民")
        case .idiot: return appState.localized("Idiot", "白痴")
        case .guardRole: return appState.localized("Guard", "守卫")
        case .whiteWolfKing: return appState.localized("White Wolf King", "白狼王")
        case .wolfKing: return appState.localized("Wolf King", "狼王")
        case .dreamCatcher: return appState.localized("Dream Catcher", "摄梦人")
        case .mechWolf: return appState.localized("Mech Wolf", "机械狼")
        case .spiritCaller: return appState.localized("Spirit Caller", "通灵师")
        case .poisoner: return appState.localized("Poisoner", "毒师")
        case .maskedMan: return appState.localized("Masked Man", "蒙面人")
        case .treasureThief: return appState.localized("Treasure Thief", "盗宝大师")
        }
    }

    private func localizedRoleDescription(_ role: RoleType) -> String {
        switch role {
        case .werewolf:
            return appState.localized(
                "You belong to the wolf faction and eliminate one player each night.",
                "你属于狼人阵营，每晚击杀一名玩家。"
            )
        case .seer:
            return appState.localized(
                "You investigate one player each night and learn whether they are Wolf or Good.",
                "你每晚查验一名玩家，得知其是狼人还是好人。"
            )
        case .witch:
            return appState.localized(
                "You may save the attacked player with Elixir or poison another player.",
                "你可以使用解药救人，或使用毒药毒杀一名玩家。"
            )
        case .hunter:
            return appState.localized(
                "Your gun status matters when you die.",
                "你死亡时的开枪状态很重要。"
            )
        case .villager:
            return appState.localized(
                "You have no night action. Use discussion and voting to find the wolves.",
                "你没有夜间行动，请通过发言和投票找出狼人。"
            )
        case .idiot:
            return appState.localized(
                "Some boards allow you to reveal instead of dying when exiled.",
                "部分板子中你被公投时会翻牌而不直接死亡。"
            )
        case .guardRole:
            return appState.localized(
                "Protect one player each night, but not the same player on consecutive nights.",
                "你每晚守护一名玩家，但不能连续两晚守同一人。"
            )
        case .whiteWolfKing:
            return appState.localized(
                "A wolf role with a daytime self-destruction ability.",
                "拥有白天自爆能力的狼人角色。"
            )
        case .wolfKing:
            return appState.localized(
                "A wolf role that may take a final shot after death.",
                "死亡后可能发动最终一枪的狼人角色。"
            )
        case .dreamCatcher:
            return appState.localized(
                "Choose a sleepwalker and apply dream-state rules.",
                "选择梦游者并触发摄梦规则。"
            )
        case .mechWolf:
            return appState.localized(
                "On the first night, you copy another role's skill.",
                "首夜复制其他角色的技能。"
            )
        case .spiritCaller:
            return appState.localized(
                "You investigate a player and learn their exact role.",
                "你查验一名玩家并得知其准确身份。"
            )
        case .poisoner:
            return appState.localized(
                "Use poison on boards that include the Poisoner.",
                "在包含毒师的板子中发动夜间毒杀。"
            )
        case .maskedMan:
            return appState.localized(
                "Your death may be delayed depending on board rules.",
                "你的死亡可能根据板子规则延后结算。"
            )
        case .treasureThief:
            return appState.localized(
                "Interact with hidden bottom cards and disguise mechanics.",
                "与底牌和伪装机制互动。"
            )
        }
    }

    // MARK: - Bottom Debug Panel

    private var debugConsole: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("> Room: \(engine.roomCode)")
            Text("> Seat: \(engine.mySeatNumber.map(String.init) ?? "-")")
            Text("> Phase: \(engine.currentPhase.rawValue)")
        }
        .font(.system(size: 12, weight: .regular, design: .monospaced))
        .foregroundColor(palette.accent.opacity(0.92))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.black.opacity(0.24))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color.white.opacity(0.06), lineWidth: 1)
                )
        )
    }

    // MARK: - Actions

    private func rollStartingSeat() {
        let aliveSeats = engine.aliveSeatNumbers()
        guard !aliveSeats.isEmpty else { return }

        if let picked = aliveSeats.randomElement() {
            engine.setSpeechStartingSeat(picked)
        }
    }

    private func cycleTheme() {
        let themes = AppTheme.allCases
        guard let currentIndex = themes.firstIndex(of: appState.theme) else {
            appState.theme = .crimson
            return
        }

        let nextIndex = (currentIndex + 1) % themes.count
        appState.theme = themes[nextIndex]

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    private func toggleVoice() {
        appState.isVoiceEnabled.toggle()

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()

        JudgeSpeechManager.shared.isEnabled = appState.isVoiceEnabled

        if !appState.isVoiceEnabled {
            JudgeSpeechManager.shared.stopSpeaking()
        } else {
            speakCurrentContext(force: true)
        }
    }

    // MARK: - Automatic Narration

    private func speakCurrentContext(force: Bool) {
        guard appState.isVoiceEnabled else { return }

        JudgeSpeechManager.shared.isEnabled = appState.isVoiceEnabled

        let text: String
        let key: String

        if engine.hasPendingSpecialShot {
            key = "special_shot_\(engine.dayCount)"
            text = appState.localized(
                "Special action. Select a target for the death shot.",
                "特殊行动，请选择死亡一枪的目标。"
            )
        } else {
            switch engine.currentPhase {
            case .roleReveal:
                key = "role_reveal"
                text = appState.localized(
                    "Role reveal phase. Review your identity card.",
                    "身份揭示阶段，请查看你的身份牌。"
                )

            case .nightPhase:
                key = "night_\(engine.activeRoleAtNight?.rawValue ?? "none")"
                text = engine.currentJudgeScript(language: appState.language)
                    ?? appState.localized("Night phase.", "夜晚阶段。")

            case .casualtyAnnouncement:
                key = "casualty_\(engine.dayCount)"
                text = appState.localized("Night casualties are being announced.", "正在宣布夜间结果。")

            case .sheriffElection:
                key = engine.isSheriffVote ? "sheriff_vote" : "sheriff_signup"
                text = engine.isSheriffVote
                    ? appState.localized("Sheriff vote begins.", "警长投票开始。")
                    : appState.localized("Sheriff election begins.", "上警阶段开始。")

            case .daySpeechSetup:
                key = "speech_setup_\(engine.dayCount)"
                text = appState.localized(
                    "Please determine the starting speaker and direction.",
                    "请确定起始发言位和发言方向。"
                )

            case .dayDiscussion:
                key = "day_discussion_\(engine.dayCount)"
                text = appState.localized("Day discussion begins.", "白天讨论开始。")

            case .dayVoting:
                key = "day_vote_\(engine.dayCount)"
                text = appState.localized("Exile voting begins.", "放逐投票开始。")

            case .gameOver:
                key = "game_over"
                text = engine.winner ?? appState.localized("Game over.", "游戏结束。")

            default:
                key = "phase_\(engine.currentPhase.rawValue)"
                text = ""
            }
        }

        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }

        if force {
            JudgeSpeechManager.shared.forceSpeak(
                key: key,
                text: text,
                languageCode: appState.language.localeIdentifier,
                interrupt: true
            )
        } else {
            JudgeSpeechManager.shared.speakIfNeeded(
                key: key,
                text: text,
                languageCode: appState.language.localeIdentifier,
                interrupt: true
            )
        }
    }
}
