import AVFoundation
#if os(macOS)
import AppKit
#endif

/// Short sound effects. On the Mac these are the sounds built into macOS;
/// on iPad and iPhone, matching sounds bundled with the app (Sounds/kitty-*.wav; named so the Mac never picks them up instead of its own).
enum Sounds {
    static func correct() { play("Glass") }
    static func wrong() { play("Basso") }
    static func lessonDone() { play("Hero") }
    static func pop() { play("Pop") }

    // Cat room (all at 70% of their normal loudness)
    private static let cat: Float = 0.7
    static func rewardDrop() { play("Bottle", volume: 0.6 * cat) }
    static func land() { play("Pop", volume: 0.7 * cat) }
    static func nom() { play("Tink", volume: 0.35 * cat) }
    static func swat() { play("Morse", volume: 0.3 * cat) }
    static func scratch() { play("Tink", volume: 0.2 * cat) }
    static func purr() { play("Purr", volume: 0.8 * cat) }
    static func happy() { play("Purr", volume: 0.6 * cat) }

    private static func play(_ name: String, volume: Float = 1) {
        guard Prefs.defaults.bool(forKey: Prefs.soundEffects) else { return }
        #if os(macOS)
        // A fresh copy each time so quick repeats are not cut off.
        guard let sound = NSSound(named: NSSound.Name(name))?.copy() as? NSSound else { return }
        sound.volume = volume
        sound.play()
        #else
        // Audio work happens off the main thread so the screen never stutters.
        audioQueue.async {
            guard let url = Bundle.main.url(forResource: "kitty-" + name, withExtension: "wav"),
                  let player = try? AVAudioPlayer(contentsOf: url) else { return }
            player.volume = volume
            player.play()
            playing.append(player)
            playing.removeAll { !$0.isPlaying && $0 !== player }
        }
        #endif
    }

    #if !os(macOS)
    private static let audioQueue = DispatchQueue(label: "KittySpelling.sounds", qos: .userInitiated)

    /// Players must be kept alive while they play. Only touched on `audioQueue`.
    private static var playing: [AVAudioPlayer] = []

    /// Play sounds and speech even when the silent switch is on.
    /// Done on the audio queue: activating the session can take a moment.
    static func setUpAudioSession() {
        audioQueue.async {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }
    #endif
}
