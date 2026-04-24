Lycan – A Multiplayer Werewolf Moderator and Player Assistant App

Demo: https://youtu.be/FbAEFSmrZUQ
1. Context: Where the Previous Update Left Off
In the previous development update, the project had already moved beyond the concept stage into a functioning iOS prototype. At that point, Lycan already included the core data models, a phase-based GameEngine, JSON board loading, room creation and joining, a multiplayer lobby, judge mode, role reveal, day/night phase flow, voting-related logic, and a grimoire/reference section. The earlier report also documented that MultipeerConnectivity had begun working on real hardware and that I was starting to redesign the day discussion experience toward a clearer speaker-order system rather than only a single overall timer.
2. Major Progress Since the Previous Submission
Since last report, the project has advanced from a mostly functional prototype into a much more polished and testable system. The biggest progress was not a single feature, but the overall integration of user interface design, local judge-mode simulation, multiplayer testing across real devices, and player-specific presentation. I was able to run the 4-player board successfully across four devices and record the session. This means the project is no longer only theoretically multiplayer; it has now been exercised in an actual multi-device setup.
At this stage, the app is no longer just a rules engine with placeholder screens. It now has a more complete presentation layer, stronger player-facing onboarding, a profile and personalization layer, a bilingual interface flow, and a much more usable judge mode for testing multiple board configurations without needing a full in-person group every time.
3. New Interface and Experience Work Completed
3.1 Cinematic splash sequence and opening presentation
One of the most visible additions was a redesigned opening splash sequence. The app now presents a slower 3D-style montage of role cards using multiple poster assets, with a deliberate hold so the cards can be read before the app transitions into the main interface. This was designed to make the app feel more like a ritualized moderator experience instead of a purely utilitarian tool. In the current SplashView implementation, the sequence animates a card montage, plays a wolf howl sound effect from wolf_howl.mp3, and then uses Apple’s built-in speech synthesis to speak the closing line in the selected language. 
This opening sequence was also part of an iterative visual design process. Earlier versions felt too fast and visually confusing, especially on smaller screens. I gradually slowed the pacing, improved spacing, and made the final voice line appear as a distinct closing moment rather than just another moving graphic.
3.2 Apple built-in voice playback and bilingual closing narration
A major usability improvement was adding Apple’s built-in AVSpeechSynthesizer for spoken narration. In the current splash audio controller, the app switches between Chinese and English by setting the spoken text and voice code based on the current language. The current implementation speaks “天黑，请闭眼。” for Chinese and “Night falls. Close your eyes.” for English after the wolf howl. This means the app now includes language-sensitive system speech without requiring custom recorded voice files for every instruction. 
This is important for the project because Lycan is intended to function as a moderator assistant. Voice guidance is therefore not just a cosmetic addition; it is a core interaction cue that helps signal game transitions in a more natural way.
3.3 Profile, display name, avatar, and appearance customization
Another major area of work was the profile and personalization layer. I added a dossier/profile interface where the player can rename themselves, save a display name, and select an appearance theme. I also added multiple theme color palettes so the app can feel less like a fixed prototype and more like a personalized game tool.
During this process, I initially experimented with allowing arbitrary profile-image style customization. However, this introduced instability because storing large user-selected image data inside app persistence was a bad fit for the rest of the project, especially while I was also debugging multiplayer discovery and state synchronization. To reduce this risk, I pivoted away from heavy free-form image storage and toward lightweight built-in avatar choices / Apple system-based visual identity options. The reasoning was practical: built-in avatar choices are much smaller, safer, and more consistent across screens, and they avoid the possibility of large image blobs interfering with app reliability during active development.
This profile work also required aligning related views so that personalization behaved consistently across the app, including the dossier/profile area and the rest of the tab-based interface.
3.4 Bilingual language switching
The app now successfully supports both Chinese and English presentation across key parts of the interface. This includes not only labels and instructions in the gameplay flow, but also the splash voice line and language-sensitive system speech behavior in the opening sequence. Bilingual switching is especially important for this project because the app is meant to be understandable to different players and not locked into only one language presentation.
4.Gameplay and System Progress
4.1Judge Mode Expansion and Board Logic Coverage
Judge mode has become one of the most important parts of this project’s development process. Rather than being a simple placeholder screen, it now functions as a serious local simulation environment for testing board logic, phase transitions, role actions, voting behavior, and edge cases without requiring a full multiplayer setup. This has been especially valuable because I do not always have enough real devices or human participants to simulate larger 9-player or 12-player sessions during development.
Expanding judge mode was also much more complex than just adding a local start button. Each board represents a different combination of player counts, role pools, night-step order, public and private information flow, and board-specific rule exceptions. Supporting these boards required repeated iterations across the game engine, JSON-based board loading, board-rule runtime logic, role action files, bot-assisted simulation behavior, and UI phase transitions. In practice, this part of the project went through many rounds of debugging and restructuring before the board flows became stable enough to test from beginning to end.
At the current stage, judge mode can be used to load and simulate multiple boards, including

4-Player MVP (4P)
6-Player Standard (6P)
9-Player Standard (9P)
12-Player Idiot (12P)
12-Player White Wolf King (12P)
12-Player Wolf King & Dream Catcher (12P)
12-Player Mech Wolf & Spirit Caller (12P)
12-Player Treasure Thief (12P)
This is a major step forward because these boards are not just cosmetic variations; each one introduces different requirements for role assignment, night sequencing, discussion flow, voting structure, and win-condition handling.
What makes this progress especially meaningful is that the project is no longer only demonstrating isolated screens. Judge mode allows me to test whether a full board can move through role reveal, night actions, casualty announcement, speech setup, day discussion, voting, and game-over resolution in a structured way. Even when a board still relies on bot-assisted testing rather than a full human session, reaching a point where the entire board logic can execute is already a significant technical milestone.
At the same time, judge mode is still a development tool rather than a final claim that every advanced board has been fully validated in real social play. Large-board testing still depends heavily on simulated players and bot-assisted behavior, and some advanced board-specific exceptions will need additional refinement. Even so, judge mode has become essential to the project because it makes complex rules testable, reveals logic bugs earlier, and allows the app to keep progressing even when full-scale real-device sessions are not always available.
4.2 Real-device multiplayer testing
A major milestone in this iteration is that I successfully ran the 4-player board across four devices and recorded the result. This goes significantly beyond the earlier report, which described multiplayer connectivity as working in principle on real hardware. In this phase, I was able to test the app as an actual multi-device experience rather than only a judge-mode or simulated system.
Video documentation of the 4-device 4-player run: https://youtu.be/FbAEFSmrZUQ
4.3 Multiplayer debugging and the AWDL / local peer-to-peer connection problem
One of the most important parts of this development cycle was not just adding new features, but debugging the failures introduced while the app was becoming more complex. A significant amount of work went into diagnosing peer-to-peer connection failures related to Apple’s local discovery behavior (AWDL / MultipeerConnectivity-style local peer discovery and handshake behavior). This debugging process turned out to be highly educational because the problem was not simply “networking is broken”; rather, it involved repeated cycles of testing permissions, room advertisement, joining retries, device discovery, and app-side state assumptions. The earlier PDF already documented that the app relied on MultipeerConnectivity and AWDL-related local discovery behavior. 
Stability Debugging During UI Personalization
profile / avatar customization initially introduced instability 
storing large user-selected images was risky for app persistence and testing 
this debugging process was important because it overlapped with multiplayer/AWDL troubleshooting, making it difficult to distinguish UI-storage bugs from networking problems 
the solution direction moved toward a lighter and more stable avatar strategy
A particularly instructive part of this debugging process was that seemingly unrelated UI or persistence choices could complicate network debugging. The avatar/profile-image experiment described earlier became part of this story: large image persistence and unstable profile state made it harder to isolate whether failures were caused by networking, data persistence, or UI state. This led me to simplify the avatar approach and favor safer built-in avatar identity options while continuing to stabilize peer discovery and room joining.
The long debugging trail itself is important evidence of iteration. Rather than only adding features, I had to repeatedly test, identify regressions, roll changes back, and separate cosmetic UI work from core game and networking logic.
4.4 Speaking flow, dice, and day-phase usability
Building on the goals described in the previous report, I continued refining the day-phase experience. The earlier report specifically identified the speaker-order redesign as an active goal. In this iteration, I worked on clearer speech setup, the dice-based selection of the starting speaker, direction selection, and a more understandable sequence for moving into day discussion and voting. Even when some versions required rollback or repair, the project clearly advanced beyond a single monolithic discussion state and toward a more structured moderator-style day flow.
5. What Is Working Now
At the current milestone, the project includes the earlier foundation documented in the previous report—game engine, JSON board loading, room creation/joining, role reveal, day/night flow, voting logic, judge mode, and real-device connectivity in some working form—plus a substantial layer of new presentation and testing work. In practical terms, the project now includes:
• a 3D-style animated splash sequence with role-card montage
• wolf_howl.mp3 in the opening sequence
• Apple built-in speech synthesis for the splash closing line in Chinese and English
• profile/dossier personalization with display-name editing
• appearance/theme color customization
• safer built-in avatar direction instead of large arbitrary image persistence
• successful bilingual UI/language switching in major flows
• judge mode that can simulate multiple boards locally
• successful four-device testing of the 4-player board
• continued bot-assisted support for testing when a full live table is not available
6. Remaining Problems and What I Learned From Them
This iteration also showed me that adding visible features often reveals deeper architectural problems. Several times, I had to stop adding UI and instead trace failures through state synchronization, navigation, persistence, or multiplayer retries. The project therefore improved not only through new screens, but also through repeated debugging and rollback. This was frustrating during development, but it was also an important part of real iteration.
The most meaningful lesson from this cycle is that a quality interactive project does not emerge from building straight ahead in one pass. It requires careful iteration: add a feature, test it, discover unintended interactions, simplify where necessary, and then rebuild on a more stable base.
7. Future Development
Three current issues remain as future development targets.
• Night audio is not fully finished yet. I have added night_theme_loop.mp3 as a planned night-phase sound layer, but it is not consistently triggering successfully during night transitions.
• After a game ends, the app currently does not yet provide a clear button or flow to return directly to the lobby / hall for the next round.
Casualty / Announcement / Transition
Casualty Announcement Phase 
Transition from Night Phase to Day Phase 
This phase is currently implemented, but the transition happens too quickly in the present build, making the casualty / death announcement moment easy to miss during gameplay. As a result, the emotional and informational impact of this stage is not fully realized for players.
In future iterations, I plan to refine the pacing of this transition by introducing a clearer pause or staged reveal, allowing players enough time to register whether any casualties occurred and who has been eliminated. This adjustment will help strengthen the readability of the game flow and reinforce the dramatic rhythm between the night resolution and the start of the day discussion phase.
8. Conclusion
Compared with the previous development update, this iteration represents a major step forward in both polish and practical testing. The project now has a stronger player-facing identity, clearer onboarding, bilingual presentation, a much more useful judge mode, and successful four-device testing of the 4-player board. Just as importantly, the difficult AWDL / peer-to-peer debugging process revealed how fragile complex interactive systems can become when UI, persistence, and networking all evolve at the same time. That debugging work was not separate from the project’s progress; it was a central part of the progress itself.
Overall, Lycan is now much closer to functioning as a real moderator and player-assistant app for Werewolf rather than only a prototype of isolated screens or logic fragments.
Appendix A. Project Architecture and File Responsibilities
A.1 High-Level Project Structure
App/ – app-level state and root app entry 
Audio/ – bundled audio assets used for atmosphere and narration 
DATA JSON File/ – JSON configuration for boards, roles, flow, tactics, templates, and lexicon 
GameLogic/Phases/ – per-phase flow views and managers 
Roles/ – role-specific action handlers 
Models/ – shared data models and advanced board support 
Rules/ – rule engines, runtime rule handling, bot decision support, and the main game engine 
Services/ – networking, speech/audio-related services 
UI/ – gameplay screens, menus, profile, dossier, splash, theme system, and reference pages 
A.2 File Responsibilities
App
AppState.swift
Stores long-lived app-wide settings such as language, theme/appearance, login-related state, splash preferences, and user-facing profile values. 
LycanApp.swift
Root application entry point. Creates and injects long-lived state objects such as AppState and GameEngine. 
Audio
wolf_howl.mp3
Introductory atmospheric sound used during splash / opening presentation. 
night_theme_loop.mp3
Intended looping background track for the night phase. Currently added to the project, but reliable triggering remains an unfinished issue for future development. 
DATA JSON File
Boards.json
Defines supported boards, player counts, board-specific rule text, and board metadata. 
Flow.json
Defines high-level flow information used to structure the game sequence. 
Lexicon.json
Stores terminology / glossary-style content for in-app explanation and reference. 
Roles.json
Defines role metadata and role-related descriptive content. 
Tactics.json
Stores strategy/help reference content. 
Templates.json
Provides reusable template content for in-app presentation and structured content generation. 
GameLogic / Phases
DayDiscussionView.swift
UI and phase logic support for the day discussion stage. 
GameOverView.swift
End-of-game result presentation. 
NightAudioManager.swift
Handles attempted night-phase background music playback. 
NightPhaseManager.swift
Coordinates night-step sequencing, night role order, and transitions between role actions. 
Roles
The Roles/ directory contains role-specific action handlers. These files isolate the logic for what each role is allowed to do during its turn, how targets are validated, and how the engine state is updated afterward.
DreamCatcherAction.swift – Dream Catcher action behavior 
GuardAction.swift – Guard protection logic 
HunterAction.swift – Hunter-related action handling 
IdiotAction.swift – Idiot-specific behavior 
MechWolfAction.swift – Mech Wolf role logic 
PoisonerAction.swift – Poisoner night interaction logic 
RoleActionProtocol.swift – Shared interface used by role action handlers 
SeerAction.swift – Seer investigation logic 
SpiritCallerAction.swift – Spirit Caller interaction logic 
TreasureThiefAction.swift – Treasure Thief role logic 
WerewolfAction.swift – Werewolf kill-phase logic 
WitchAction.swift – Witch rescue/poison decision logic 
Models
GameEngine+AdvancedRoleSupport.swift
Extensions that support more advanced role behavior and non-basic board requirements. 
GameEngine+BoardSpecialRules.swift
Encodes special-case logic tied to particular boards or role/rule combinations. 
GameEngine+JudgeMode.swift
Judge-mode helper logic for local testing, simulation support, and non-networked board control. 
GameModels.swift
Core shared model definitions such as players, phases, roles, seats, and state payloads. 
GrimoireModels.swift
Model structures for the in-app reference / grimoire section. 
NetworkModels.swift
Payload and network data structures used for multiplayer synchronization. 
Rules
BoardRuleEngine.swift
Interprets and enforces board-specific rule behavior. 
BoardRuleRuntime.swift
Stores live runtime rule state during a match. 
BotDecisionEngine.swift
Provides bot-assisted simulation decisions for testing and filling missing seats. 
GameEngine.swift
Central gameplay state machine. Controls role reveal, night flow, casualties, discussion, voting, sheriff-related phases, win/loss checks, and overall progression through a match. 
Services
JudgeSpeechManager.swift
Handles Apple system speech / narration behavior used for judge-style guidance and spoken prompts. 
MultipeerManager.swift
Real-device networking manager built on Apple’s MultipeerConnectivity framework. Handles local device discovery, room-based connection, invitations, retry behavior, and payload transmission. 
UI
BoardDetailView.swift – detailed board reference screen 
ContentView.swift – root content routing / main navigation shell 
CreateRoomView.swift – host-side room creation flow 
DiceView.swift – dice roll UI for determining speaking order 
DossierView.swift – profile / dossier / user-facing account-style settings page 
GameLobbyView.swift – waiting room / lobby before match start 
GameView.swift – primary in-match interface for role reveal, night actions, discussion, voting, and results 
GrimoireView.swift – reference library for boards, roles, and supporting information 
Judgesetupview.swift – local judge-mode setup interface 
LoginView.swift – entry / login-facing screen 
MainTabView.swift – main tab container and top-level app navigation 
ProfileView.swift – profile configuration interface 
RoleDetailView.swift – detailed role reference page 
RoleRevealCard.swift – role reveal card presentation component 
SeatNode.swift – reusable seat-circle / player-seat interaction component 
SplashView.swift – opening cinematic / splash sequence, including 3D identity-card presentation, wolf howl, and language-aware closing narration 
ThemeBackground.swift – reusable visual background layer 
ThemeSystem.swift – appearance / theme palette definitions 
Appendix B. Build Configuration and Target Setup Notes
Audio files such as wolf_howl.mp3 and night_theme_loop.mp3 must be included in the app target. 
These files also need to appear in Build Phases → Copy Bundle Resources. 
Several debugging sessions showed that even when a file appears in the project navigator, it may still fail at runtime if it is not correctly bundled in the target. 
B.2 Local Network / Multipeer Setup
Real-device multiplayer required correct Info.plist settings for local-network usage and Bonjour service declaration. 
The project needed Privacy - Local Network Usage Description and Bonjour services entries that matched the MultipeerConnectivity service configuration. 
This became an important debugging milestone because device discovery could silently fail if these values were missing or inconsistent. 
B.3 Target Membership and Project Hygiene
During iteration, duplicate files or accidental extra references could create confusing build errors such as redeclarations and missing-type errors. 
A consistent workflow was necessary: keep only one active version of key files, verify target membership, and avoid leaving temporary replacement files inside the target. 
Appendix C. UI Interface
