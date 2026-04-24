import Foundation
import AVFoundation

// MARK: - Judge Speech Manager
// Central speech controller for:
// - splash narration
// - automatic judge prompts
// - forced phase announcements
//
// This file is the only speech manager used by the app.
// Do not create another SpeechManager type.

@MainActor
final class JudgeSpeechManager: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = JudgeSpeechManager()

    var isEnabled: Bool = true

    private let synthesizer = AVSpeechSynthesizer()
    private var lastSpokenKey: String?
    private var lastSpokenText: String?
    private var lastSpeakDate: Date?

    private override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - Public API

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    func resetMemory() {
        lastSpokenKey = nil
        lastSpokenText = nil
        lastSpeakDate = nil
    }

    func speakIfNeeded(
        key: String,
        text: String,
        languageCode: String,
        interrupt: Bool = true
    ) {
        guard isEnabled else { return }

        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        if shouldSuppressDuplicate(key: key, text: cleaned) {
            return
        }

        speakInternal(
            key: key,
            text: cleaned,
            languageCode: languageCode,
            interrupt: interrupt
        )
    }

    func forceSpeak(
        key: String,
        text: String,
        languageCode: String,
        interrupt: Bool = true
    ) {
        guard isEnabled else { return }

        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        speakInternal(
            key: key,
            text: cleaned,
            languageCode: languageCode,
            interrupt: interrupt
        )
    }

    // MARK: - Internal Speaking

    private func speakInternal(
        key: String,
        text: String,
        languageCode: String,
        interrupt: Bool
    ) {
        if interrupt {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = preferredVoice(for: languageCode)
        utterance.rate = speechRate(for: languageCode)
        utterance.pitchMultiplier = pitch(for: languageCode)
        utterance.volume = 1.0
        utterance.preUtteranceDelay = 0.03
        utterance.postUtteranceDelay = 0.06

        lastSpokenKey = key
        lastSpokenText = text
        lastSpeakDate = Date()

        synthesizer.speak(utterance)
    }

    private func shouldSuppressDuplicate(key: String, text: String) -> Bool {
        let now = Date()

        if let lastDate = lastSpeakDate,
           now.timeIntervalSince(lastDate) < 0.85 {
            if lastSpokenKey == key || lastSpokenText == text {
                return true
            }
        }

        return false
    }

    private func preferredVoice(for languageCode: String) -> AVSpeechSynthesisVoice? {
        if let exactVoice = AVSpeechSynthesisVoice(language: languageCode) {
            return exactVoice
        }

        if languageCode.lowercased().contains("zh") {
            return AVSpeechSynthesisVoice(language: "zh-CN")
        } else {
            return AVSpeechSynthesisVoice(language: "en-US")
        }
    }

    private func speechRate(for languageCode: String) -> Float {
        if languageCode.lowercased().contains("zh") {
            return 0.42
        } else {
            return 0.46
        }
    }

    private func pitch(for languageCode: String) -> Float {
        if languageCode.lowercased().contains("zh") {
            return 0.92
        } else {
            return 0.96
        }
    }
}
