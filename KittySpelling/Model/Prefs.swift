import Foundation

/// Settings keys and defaults (stored in UserDefaults, shown in the Settings window).
enum Prefs {
    static let speechRate = "speechRate"            // 0.5 … 1.1, multiplied by the normal rate
    static let voiceID = "voiceID"                  // "" = best English voice installed
    static let soundEffects = "soundEffects"        // Bool
    static let catMeow = "catMeow"                  // Bool
    static let reviewWordCount = "reviewWordCount"  // 0 … 5

    static func register() {
        UserDefaults.standard.register(defaults: [
            speechRate: 0.85,
            voiceID: "",
            soundEffects: true,
            catMeow: true,
            reviewWordCount: 2,
        ])
    }

    static var defaults: UserDefaults { .standard }
}
