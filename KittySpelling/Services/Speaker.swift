import AVFoundation
import Observation

/// Reads words aloud with the built-in Mac English voice.
@Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    private(set) var isSpeaking = false
    /// When the last utterance finished (used for the 3–6 s repeat).
    private(set) var lastFinished = Date.distantPast

    @ObservationIgnored private let synth = AVSpeechSynthesizer()
    @ObservationIgnored private let voice: AVSpeechSynthesisVoice?
    @ObservationIgnored private var currentUtterance: AVSpeechUtterance?

    override init() {
        // Use an English voice even if the Mac's own language is not English.
        // Prefer the best quality one that is installed.
        let english = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }
        let preferred = english.filter { $0.language == "en-US" || $0.language == "en-GB" }
        voice = (preferred.isEmpty ? english : preferred)
            .max { $0.quality.rawValue < $1.quality.rawValue }
            ?? AVSpeechSynthesisVoice(language: "en-US")
        super.init()
        synth.delegate = self
    }

    func say(_ text: String, slow: Bool = false) {
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slow ? 0.7 : 0.85)
        utterance.preUtteranceDelay = 0.1
        currentUtterance = utterance
        isSpeaking = true
        synth.speak(utterance)
    }

    func stop() {
        currentUtterance = nil
        synth.stopSpeaking(at: .immediate)
        isSpeaking = false
        lastFinished = Date()
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        ended(utterance)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        ended(utterance)
    }

    /// Only the utterance we are waiting for counts; a cancelled older one
    /// must not mark a newer one as finished.
    private func ended(_ utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            guard utterance === self.currentUtterance else { return }
            self.currentUtterance = nil
            self.isSpeaking = false
            self.lastFinished = Date()
        }
    }
}
