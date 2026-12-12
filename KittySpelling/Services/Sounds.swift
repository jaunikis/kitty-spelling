import AppKit

/// Short sound effects, using the sounds built into macOS.
enum Sounds {
    static func correct() { play("Glass") }
    static func wrong() { play("Basso") }
    static func lessonDone() { play("Hero") }
    static func pop() { play("Pop") }

    private static func play(_ name: String) {
        // A fresh copy each time so quick repeats are not cut off.
        guard let sound = NSSound(named: NSSound.Name(name))?.copy() as? NSSound else { return }
        sound.play()
    }
}
