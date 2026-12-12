import AVFoundation
import Observation

/// Reads words aloud with the built-in Mac English voice.
@Observable
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    private(set) var isSpeaking = false
    /// When the last utterance finished (used for the 3–6 s repeat).
    private(set) var lastFinished = Date.distantPast

    @ObservationIgnored private let synth = AVSpeechSynthesizer()
    @ObservationIgnored private var currentUtterance: AVSpeechUtterance?

    override init() {
        super.init()
        synth.delegate = self
        // Find the voices in the background so the first word isn't slow.
        DispatchQueue.global(qos: .userInitiated).async { _ = Speaker.englishVoices }
    }

    /// English voices installed on this Mac, best quality first.
    /// Looked up once: listing voices can be slow on some Macs.
    static let englishVoices: [AVSpeechSynthesisVoice] = {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .sorted {
                if $0.quality.rawValue != $1.quality.rawValue { return $0.quality.rawValue > $1.quality.rawValue }
                return $0.name < $1.name
            }
    }()

    /// The voice chosen in Settings, or the best US/UK English voice.
    @ObservationIgnored private var cachedVoice: (id: String, voice: AVSpeechSynthesisVoice?)?

    private var voice: AVSpeechSynthesisVoice? {
        let chosenID = Prefs.defaults.string(forKey: Prefs.voiceID) ?? ""
        if let cached = cachedVoice, cached.id == chosenID { return cached.voice }
        let v = findVoice()
        cachedVoice = (chosenID, v)
        return v
    }

    private func findVoice() -> AVSpeechSynthesisVoice? {
        let chosen = Prefs.defaults.string(forKey: Prefs.voiceID) ?? ""
        if !chosen.isEmpty, let v = AVSpeechSynthesisVoice(identifier: chosen) { return v }
        let english = Self.englishVoices
        return english.first { $0.language == "en-US" || $0.language == "en-GB" }
            ?? english.first
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    func say(_ text: String, slow: Bool = false) {
        synth.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        let rate = Float(Prefs.defaults.double(forKey: Prefs.speechRate))
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * rate * (slow ? 0.82 : 1)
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
