import AppKit

/// Short sound effects, using the sounds built into macOS.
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
        // A fresh copy each time so quick repeats are not cut off.
        guard let sound = NSSound(named: NSSound.Name(name))?.copy() as? NSSound else { return }
        sound.volume = volume
        sound.play()
    }
}
