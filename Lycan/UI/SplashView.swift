import SwiftUI
import AVFoundation

// MARK: - Splash View
// Slower, cleaner ritual-style splash sequence:
// 1. Cards fade and spread into place
// 2. Hold briefly so the montage is readable
// 3. Play wolf howl
// 4. Speak "Night falls... close your eyes."
// 5. Transition into the app

struct SplashView: View {
    @Bindable var appState: AppState

    let roles = [
        "poster_witch",
        "poster_seer",
        "poster_hunter",
        "poster_guard",
        "poster_spirit_caller",
        "poster_idiot",
        "poster_villager",
        "poster_cupid"
    ]

    @State private var hasStarted = false
    @State private var isAnimating = false
    @State private var showClosingLine = false
    @State private var closingLineOpacity: Double = 0.0
    @State private var audioController = SplashAudioController()

    private var palette: ThemePalette {
        ThemeSystem.palette(for: appState.theme)
    }

    var body: some View {
        ZStack {
            ThemeBackground(theme: appState.theme)

            diffuseGlowLayer

            montageLayer
                .offset(y: -40)

            if showClosingLine {
                closingVoiceText
            }
        }
        .onAppear {
            guard !hasStarted else { return }
            hasStarted = true
            startSequence()
        }
    }

    // MARK: - Visual Layers

    private var diffuseGlowLayer: some View {
        ZStack {
            Circle()
                .fill(palette.primary.opacity(0.18))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(x: -130, y: -220)

            Circle()
                .fill(palette.secondary.opacity(0.14))
                .frame(width: 300, height: 300)
                .blur(radius: 90)
                .offset(x: 140, y: -40)

            Circle()
                .fill(palette.accent.opacity(0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 90)
                .offset(x: -10, y: 220)
        }
    }

    private var montageLayer: some View {
        ZStack {
            ForEach(Array(roles.enumerated()), id: \.offset) { index, role in
                splashCard(for: role, index: index)
            }
        }
    }

    private var closingVoiceText: some View {
        VStack {
            Spacer()

            VStack(spacing: 14) {
                Text(appState.language == .chinese ? "天黑了。\n请闭眼。" : "Night falls.\nClose your eyes.")
                    .font(.system(size: appState.language == .english ? 24 : 26, weight: .black, design: .serif))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .padding(.horizontal, 24)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(closingLineOpacity)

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
                    .frame(width: 180, height: 2)
                    .opacity(closingLineOpacity)
            }
            .padding(.bottom, 120)
        }
        .transition(.opacity)
    }

    // MARK: - Card Montage

    private func splashCard(for assetName: String, index: Int) -> some View {
        let base = Double(index - (roles.count / 2))
        let angle = base * 4.0
        let xOffset = isAnimating ? CGFloat(base) * 24 : 0
        let yOffset = isAnimating ? CGFloat(abs(base)) * 6 : 18
        let rotation3D = isAnimating ? angle : -35.0
        let scale = isAnimating ? 1.0 : 0.84
        let opacity = isAnimating ? 1.0 : 0.0

        return Group {
            if UIImage(named: assetName) != nil {
                Image(assetName)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [palette.primary.opacity(0.8), palette.secondary.opacity(0.55)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Image(systemName: "sparkles.rectangle.stack.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
        }
        .frame(width: 150, height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: palette.primary.opacity(0.24), radius: 18, y: 12)
        .rotation3DEffect(
            .degrees(rotation3D),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.82
        )
        .rotationEffect(.degrees(isAnimating ? angle * 0.35 : 0))
        .scaleEffect(scale)
        .offset(x: xOffset, y: yOffset)
        .opacity(opacity)
        .animation(
            .spring(response: 1.0, dampingFraction: 0.82)
                .delay(Double(index) * 0.3),
            value: isAnimating
        )
    }

    // MARK: - Sequence

    private func startSequence() {
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.prepare()
        impact.impactOccurred()

        withAnimation(.easeOut(duration: 2)) {
            isAnimating = true
        }

        // Hold the montage on screen before starting audio.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            audioController.startSequence(
                language: appState.language,
                onSpeechWillStart: {
                    withAnimation(.easeInOut(duration: 0.45)) {
                        showClosingLine = true
                        closingLineOpacity = 1.0
                    }
                },
                onSequenceFinished: {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            appState.hasSeenSplash = true
                        }
                    }
                }
            )
        }
    }
}

// MARK: - Splash Audio Controller

final class SplashAudioController: NSObject, AVAudioPlayerDelegate, AVSpeechSynthesizerDelegate {
    private var audioPlayer: AVAudioPlayer?
    private let synthesizer = AVSpeechSynthesizer()

    private var onSpeechWillStart: (() -> Void)?
    private var onSequenceFinished: (() -> Void)?
    private var currentLanguage: AppLanguage = .english

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func startSequence(
        language: AppLanguage,
        onSpeechWillStart: @escaping () -> Void,
        onSequenceFinished: @escaping () -> Void
    ) {
        self.currentLanguage = language
        self.onSpeechWillStart = onSpeechWillStart
        self.onSequenceFinished = onSequenceFinished

        playWolfHowl()
    }

    private func playWolfHowl() {
        guard let url = Bundle.main.url(forResource: "wolf_howl", withExtension: "mp3") else {
            playClosingVoice()
            return
        }

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.volume = 1.0
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
        } catch {
            playClosingVoice()
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        playClosingVoice()
    }

    private func playClosingVoice() {
        onSpeechWillStart?()

        let text: String
        let languageCode: String

        switch currentLanguage {
        case .chinese:
            text = "天黑了，请闭眼。"
            languageCode = "zh-CN"
        case .english:
            text = "Night falls. Close your eyes."
            languageCode = "en-US"
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: languageCode)
        utterance.rate = currentLanguage == .chinese ? 0.40 : 0.44
        utterance.pitchMultiplier = 0.90
        utterance.volume = 1.0

        synthesizer.speak(utterance)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onSequenceFinished?()
    }
}
