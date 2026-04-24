import Foundation
import AVFAudio

@MainActor
final class NightAudioManager {
    static let shared = NightAudioManager()

    private var player: AVAudioPlayer?

    private init() {}

    func startNightLoop() {
        guard player?.isPlaying != true else { return }

        guard let url = Bundle.main.url(forResource: "night_theme_loop", withExtension: "mp3") else {
            print("[NightAudio] Missing file: night_theme_loop.mp3")
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)

            let audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer.numberOfLoops = -1
            audioPlayer.volume = 0.35
            audioPlayer.prepareToPlay()
            audioPlayer.play()

            player = audioPlayer
            print("[NightAudio] Night loop started.")
        } catch {
            print("[NightAudio] Failed to start: \(error)")
        }
    }

    func stopNightLoop() {
        player?.stop()
        player = nil
        print("[NightAudio] Night loop stopped.")
    }
}
