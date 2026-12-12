import AVFoundation

/// A little "meow" said by a high, squeaky voice. Uses its own speech
/// synthesizer so it never cuts off the spelling word.
enum Meow {
    private static let synth = AVSpeechSynthesizer()
    private static let voice: AVSpeechSynthesisVoice? = AVSpeechSynthesisVoice(language: "en-US")

    static func say(_ text: String = ["Meow!", "Mew!", "Mrrow!", "Meow meow!"].randomElement()!) {
        guard Prefs.defaults.bool(forKey: Prefs.catMeow), !synth.isSpeaking else { return }
        let u = AVSpeechUtterance(string: text)
        u.voice = voice
        u.pitchMultiplier = 2.0
        u.rate = AVSpeechUtteranceDefaultSpeechRate * 1.1
        u.volume = 0.5
        synth.speak(u)
    }
}
