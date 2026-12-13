import Foundation
import CoreGraphics

/// The cat's little world: where the cat is, what it is doing, and the
/// items on the floor. Positions are fractions of the floor:
/// x 0 = left … 1 = right, z 0 = back wall … 1 = front.
///
/// It is a plain class (not observed by SwiftUI). The room view calls
/// `step(to:)` once per frame and then draws it.
final class CatRoom {
    enum Pose: Equatable {
        case idle, walk, run, eat, bat, chase, cuddle, sleep, scratch, sniff, groom, happy, petted, held
    }

    struct Item: Identifiable {
        let id = UUID()
        let reward: RewardItem
        var x: Double
        var z: Double
        var height: Double = 0      // points above the floor while falling
        var fallSpeed: Double = 0
        var wobble: Double = 0      // 0…1, how much it wiggles right now
        var scale: Double = 1
        var fading = false
        var opacity: Double = 1
        var isFurniture: Bool { reward.kind == .furniture }
    }

    struct Particle: Identifiable {
        let id = UUID()
        var text: String
        var x: Double          // points, room space
        var y: Double
        var vx: Double
        var vy: Double
        var age: Double = 0
        var life: Double
        var size: Double
    }

    private enum Activity {
        case none
        case going(item: UUID?, x: Double, z: Double, then: Pose, duration: Double)
        case doing(item: UUID?, pose: Pose, until: Double)
    }

    // Cat state
    private(set) var catX = 0.5
    private(set) var catZ = 0.55
    private(set) var facingRight = true
    private(set) var pose: Pose = .idle
    private(set) var poseStart: Double = 0
    private(set) var jump: Double = 0

    private(set) var level: Int
    private(set) var palette: CatPalette
    private(set) var items: [Item] = []
    private(set) var particles: [Particle] = []
    private(set) var time: Double = 0
    var roomSize = CGSize(width: 400, height: 600)

    private var activity: Activity = .none
    private var lastStep: Date?
    private var nextIdleChoice: Double = 3

    /// Where furniture goes, in the order it is won.
    private static let furnitureSpots: [(Double, Double)] = [
        (0.15, 0.08), (0.85, 0.10), (0.50, 0.04), (0.32, 0.18), (0.70, 0.22), (0.08, 0.40), (0.92, 0.45),
    ]

    init(ownedItemIDs: [String], level: Int) {
        self.level = level
        self.palette = .forLevel(level)
        var furnitureCount = 0
        for (i, id) in ownedItemIDs.enumerated() {
            guard let reward = RewardItem.byID(id) else { continue }
            if reward.kind == .furniture {
                let spot = Self.furnitureSpots[furnitureCount % Self.furnitureSpots.count]
                furnitureCount += 1
                items.append(Item(reward: reward, x: spot.0, z: spot.1))
            } else {
                // Toys lie around the floor in a stable, scattered pattern.
                let fx = 0.12 + 0.76 * fract(Double(i) * 0.618_034 + 0.21)
                let fz = 0.45 + 0.5 * fract(Double(i) * 0.414_214 + 0.37)
                items.append(Item(reward: reward, x: fx, z: fz))
            }
        }
    }

    // MARK: - Level up

    /// The jar is full: everything in the room sparkles away, the cat gets
    /// a new coat and does a big happy dance.
    func levelUp(to newLevel: Int) {
        finishCurrent(interrupted: true)
        for i in items.indices {
            items[i].fading = true
            let p = point(x: items[i].x, z: items[i].z)
            for _ in 0..<3 {
                particles.append(Particle(text: "✨", x: p.x + .random(in: -25...25), y: p.y - .random(in: 10...60),
                                          vx: .random(in: -30...30), vy: .random(in: -80 ... -30),
                                          life: 1.2, size: .random(in: 14...22)))
            }
        }
        level = newLevel
        palette = .forLevel(newLevel)
        // Confetti from the ceiling
        for _ in 0..<40 {
            particles.append(Particle(text: ["🎉", "⭐️", "🎊", "✨", "💖"].randomElement()!,
                                      x: .random(in: 0...roomSize.width), y: .random(in: -40...0),
                                      vx: .random(in: -30...30), vy: .random(in: 90...190),
                                      life: .random(in: 2.5...4), size: .random(in: 16...26)))
        }
        catX = 0.5
        catZ = 0.7
        setPose(.happy)
        activity = .doing(item: nil, pose: .happy, until: time + 2.5)
        Sounds.lessonDone()
        Meow.say("Meow meow meow!")
    }

    // MARK: - Dragging

    private enum Grab { case cat, item(UUID) }
    private var grab: Grab?
    /// Where the finger is relative to the grabbed thing's base, so it doesn't jump.
    private var grabOffset = CGSize.zero

    /// Floor position (x, z) for a point in the room, kept inside the floor.
    func floorPosition(for p: CGPoint) -> (x: Double, z: Double) {
        let floorTop = Double(roomSize.height) * 0.46
        let floorBottom = Double(roomSize.height) - 24
        let x = (Double(p.x) - 30) / max(1, Double(roomSize.width) - 60)
        let z = (Double(p.y) - floorTop) / max(1, floorBottom - floorTop)
        return (min(max(x, 0.04), 0.96), min(max(z, 0.02), 1))
    }

    /// Starts a drag if the finger/mouse is on the cat or on an item.
    /// Returns false if there is nothing there.
    @discardableResult
    func beginDrag(at p: CGPoint) -> Bool {
        if isOnCat(p) {
            stopActivityQuietly()
            grab = .cat
            let base = point(x: catX, z: catZ)
            grabOffset = CGSize(width: base.x - p.x, height: base.y - p.y)
            setPose(.held)
            Meow.say(["Mew?", "Mrrp!"].randomElement()!)
            return true
        }
        // Front-most item under the finger.
        for item in items.sorted(by: { $0.z > $1.z }) where !item.fading {
            let base = point(x: item.x, z: item.z)
            let s = scale(atDepth: item.z)
            let w = (item.isFurniture ? 115 : 52) * s
            let h = (item.isFurniture ? 135 : 52) * s
            let box = CGRect(x: base.x - w / 2, y: base.y - item.height - h, width: w, height: h)
            if box.insetBy(dx: -8, dy: -8).contains(p) {
                if case .going(let id, _, _, _, _) = activity, id == item.id { stopActivityQuietly() }
                if case .doing(let id, _, _) = activity, id == item.id { stopActivityQuietly() }
                grab = .item(item.id)
                grabOffset = CGSize(width: base.x - p.x, height: base.y - p.y)
                Sounds.pop()
                return true
            }
        }
        return false
    }

    func drag(to p: CGPoint) {
        guard let grab else { return }
        let target = CGPoint(x: p.x + grabOffset.width, y: p.y + grabOffset.height)
        let pos = floorPosition(for: target)
        switch grab {
        case .cat:
            if abs(pos.x - catX) > 0.003 { facingRight = pos.x > catX }
            catX = pos.x
            catZ = pos.z
        case .item(let id):
            guard let i = items.firstIndex(where: { $0.id == id }) else { return }
            items[i].x = pos.x
            items[i].z = pos.z
            items[i].height = 22
            items[i].fallSpeed = 0
            items[i].wobble = 0.5
            // The cat watches its toy.
            if case .none = activity { facingRight = pos.x > catX }
        }
    }

    func endDrag() {
        guard let grab else { return }
        self.grab = nil
        switch grab {
        case .cat:
            setPose(.happy)
            activity = .doing(item: nil, pose: .happy, until: time + 0.6)
            Sounds.land()
        case .item(let id):
            guard let i = items.firstIndex(where: { $0.id == id }) else { return }
            items[i].fallSpeed = -1   // let it drop the last bit
            let itemPoint = point(x: items[i].x, z: items[i].z)
            let catPoint = point(x: catX, z: catZ)
            let distance = hypot(itemPoint.x - catPoint.x, itemPoint.y - catPoint.y)
            if distance < 90 * scale(atDepth: catZ) {
                // Dropped on the cat: it plays with it (or eats it) right away.
                goPlay(with: items[i], duration: .random(in: 2.5...3.5), running: false)
            }
        }
    }

    private var isDraggingCat: Bool {
        if case .cat = grab { return true }
        return false
    }

    private func isGrabbed(_ id: UUID) -> Bool {
        if case .item(let g) = grab { return g == id }
        return false
    }

    /// Stops what the cat is doing without eating or tidying anything.
    private func stopActivityQuietly() {
        for i in items.indices { items[i].wobble = 0 }
        activity = .none
        nextIdleChoice = time + .random(in: 3...6)
    }

    // MARK: - Petting

    /// True if a tap/click at this point (room coordinates) is on the cat.
    func isOnCat(_ p: CGPoint) -> Bool {
        let base = point(x: catX, z: catZ)
        let s = scale(atDepth: catZ)
        let box = CGRect(x: base.x - 62 * s, y: base.y - 150 * s - jump, width: 124 * s, height: 155 * s)
        return box.insetBy(dx: -10, dy: -10).contains(p)
    }

    /// The child pets the cat: it leans into the hand, purrs and shows hearts.
    /// If it is busy with a new reward it just purrs and keeps going.
    func pet() {
        hearts()
        Sounds.purr()
        var busyWithReward = false
        switch activity {
        case .doing(let id, _, _), .going(let id, _, _, _, _): busyWithReward = id != nil
        case .none: break
        }
        guard !busyWithReward else { return }
        Meow.say(["Mrrr!", "Prrr meow!", "Mew!"].randomElement()!)
        activity = .doing(item: nil, pose: .petted, until: time + 2.2)
        pose = .petted
        poseStart = time
    }

    // MARK: - Rewards

    /// A new reward drops from the sky; the cat runs over to it.
    func give(_ reward: RewardItem) {
        finishCurrent(interrupted: true)

        var target: (Double, Double)
        if reward.kind == .furniture {
            let count = items.filter(\.isFurniture).count
            target = Self.furnitureSpots[count % Self.furnitureSpots.count]
            if items.contains(where: { $0.reward.id == reward.id }) {
                // Already own it: just go and enjoy it.
                if let existing = items.first(where: { $0.reward.id == reward.id }) {
                    goPlay(with: existing, duration: .random(in: 2.5...3.5), running: true)
                }
                return
            }
        } else {
            // Land somewhere not right on top of the cat.
            var x = Double.random(in: 0.12...0.88)
            if abs(x - catX) < 0.2 { x = catX > 0.5 ? x - 0.3 : x + 0.3 }
            target = (min(max(x, 0.1), 0.9), Double.random(in: 0.55...0.9))
        }

        if reward.kind == .toy, let old = items.firstIndex(where: { $0.reward.id == reward.id }) {
            // A toy the cat already has: bring that one back into play.
            items[old].x = target.0
            items[old].z = target.1
            items[old].height = 260
            items[old].fallSpeed = 0
            goPlay(with: items[old], duration: .random(in: 2.5...3.5), running: true)
            return
        }

        Sounds.rewardDrop()
        Meow.say()
        var item = Item(reward: reward, x: target.0, z: target.1)
        item.height = 260
        items.append(item)
        sparkle(atX: target.0, z: target.1, text: "✨", count: 6)
        goPlay(with: item, duration: .random(in: 2.5...3.5), running: true)
    }

    private func goPlay(with item: Item, duration: Double, running: Bool) {
        let side: Double = catX < item.x ? -1 : 1
        let standX = min(max(item.x + side * (item.isFurniture ? 0.02 : 0.1), 0.06), 0.94)
        let standZ = item.isFurniture ? min(item.z + 0.12, 1) : item.z
        let pose: Pose
        switch item.reward.action {
        case .eat: pose = .eat
        case .bat: pose = .bat
        case .chase: pose = .chase
        case .cuddle: pose = .cuddle
        case .sleep: pose = .sleep
        case .scratch: pose = .scratch
        case .sniff: pose = .sniff
        }
        activity = .going(item: item.id, x: standX, z: standZ, then: pose, duration: duration)
        setPose(running ? .run : .walk)
    }

    // MARK: - Simulation

    func step(to date: Date) {
        let dt = lastStep.map { min(date.timeIntervalSince($0), 1.0 / 20) } ?? 0
        lastStep = date
        time += dt
        guard dt > 0 else { return }

        stepItems(dt)
        stepParticles(dt)
        stepCat(dt)
    }

    private func stepItems(_ dt: Double) {
        for i in items.indices {
            if isGrabbed(items[i].id) { continue }
            if items[i].height > 0 || items[i].fallSpeed != 0 {
                items[i].fallSpeed -= 1400 * dt
                items[i].height += items[i].fallSpeed * dt
                if items[i].height <= 0 {
                    items[i].height = 0
                    if items[i].fallSpeed < -220 {
                        if items[i].fallSpeed < -500 { Sounds.land() }   // first, hard landing
                        items[i].fallSpeed = -items[i].fallSpeed * 0.35   // bounce
                    } else {
                        items[i].fallSpeed = 0
                    }
                }
            }
            items[i].wobble = max(0, items[i].wobble - dt * 1.5)
            if items[i].fading {
                items[i].opacity -= dt * 2.5
            }
        }
        items.removeAll { $0.opacity <= 0 }
    }

    private func stepParticles(_ dt: Double) {
        for i in particles.indices {
            particles[i].age += dt
            particles[i].x += particles[i].vx * dt
            particles[i].y += particles[i].vy * dt
        }
        particles.removeAll { $0.age >= $0.life }
    }

    private func stepCat(_ dt: Double) {
        let t = time - poseStart
        jump = 0
        if isDraggingCat {
            jump = 26 + sin(t * 5) * 3   // lifted up, dangling
            return
        }

        switch activity {
        case .none:
            if pose != .idle && pose != .groom && pose != .sleep { setPose(.idle) }
            if let treat = items.first(where: { $0.reward.kind == .treat && !$0.fading && $0.height == 0 }) {
                // A treat left on the floor (e.g. the cat was carried away): go eat it.
                goPlay(with: treat, duration: .random(in: 2.5...3.5), running: false)
            } else if time >= nextIdleChoice {
                chooseIdle()
            }

        case let .going(itemID, x, z, then, duration):
            let speed = pose == .run ? 0.55 : 0.28
            let dx = x - catX, dz = z - catZ
            let dist = (dx * dx + dz * dz).squareRoot()
            if abs(dx) > 0.005 { facingRight = dx > 0 }
            if pose == .run { jump = abs(sin(t * 14)) * 6 }
            if dist < 0.01 {
                // Wait for a falling item to land before starting.
                if let id = itemID, let it = item(id), it.height > 1 { break }
                catX = x; catZ = z
                if let id = itemID, let it = item(id) { facingRight = it.x >= catX }
                if itemID == nil && then == .idle {
                    activity = .none
                    nextIdleChoice = time + .random(in: 2...5)
                    setPose(.idle)
                } else {
                    activity = .doing(item: itemID, pose: then, until: time + duration)
                    setPose(then)
                }
            } else {
                let move = min(speed * dt, dist)
                catX += dx / dist * move
                catZ += dz / dist * move
            }

        case let .doing(itemID, doingPose, until):
            animateAction(doingPose, itemID: itemID, t: t, dt: dt)
            if time >= until { finishCurrent(interrupted: false) }
        }
    }

    private func animateAction(_ pose: Pose, itemID: UUID?, t: Double, dt: Double) {
        let index = itemID.flatMap { id in items.firstIndex { $0.id == id } }
        switch pose {
        case .eat:
            if let i = index {
                items[i].scale = max(0.25, 1 - t / 3.2)
                if Int(t * 6) != Int((t - dt) * 6) {
                    crumbs(atX: items[i].x, z: items[i].z)
                }
            }
            if Int(t * 1.5) != Int((t - dt) * 1.5) { floatText("nom", size: 16) }
            if Int(t * 3) != Int((t - dt) * 3) { Sounds.nom() }
        case .bat:
            if let i = index { items[i].wobble = 1 }
            if Int(t * 4) != Int((t - dt) * 4) { Sounds.swat() }
        case .chase:
            jump = abs(sin(t * 9)) * 22
            if let i = index {
                // The toy scoots away; the cat pounces after it.
                let dir: Double = facingRight ? 1 : -1
                var nx = items[i].x + dir * dt * 0.18
                if nx > 0.92 || nx < 0.08 {
                    facingRight.toggle()
                    nx = min(max(nx, 0.08), 0.92)
                }
                items[i].x = nx
                items[i].wobble = 1
                catX = nx - (facingRight ? 0.1 : -0.1)
            }
            if Int(t * 9 / .pi) != Int((t - dt) * 9 / .pi) { Sounds.swat() }
        case .cuddle, .sleep:
            if t - dt <= 0.3 && t > 0.3 { Sounds.purr() }
            if Int(t * 1.2) != Int((t - dt) * 1.2) { floatText("z", size: 18) }
        case .scratch:
            if let i = index { items[i].wobble = 0.4 }
            if Int(t * 7) != Int((t - dt) * 7) { Sounds.scratch() }
        case .sniff:
            if Int(t * 2) != Int((t - dt) * 2) { floatText("♪", size: 16) }
        case .happy:
            jump = abs(sin(t * 7)) * 30
        case .petted:
            if Int(t * 1.5) != Int((t - dt) * 1.5) { floatText("❤️", size: 18) }
        default:
            break
        }
    }

    private func finishCurrent(interrupted: Bool) {
        var itemID: UUID?
        switch activity {
        case .doing(let id, _, _): itemID = id
        case .going(let id, _, _, _, _): itemID = id
        case .none: break
        }
        activity = .none
        nextIdleChoice = time + .random(in: 3...7)

        guard let id = itemID, let i = items.firstIndex(where: { $0.id == id }) else {
            // Wandering, grooming, napping or a happy hop just ended.
            setPose(.idle)
            return
        }
        items[i].wobble = 0
        items[i].height = 0
        items[i].fallSpeed = 0
        if items[i].reward.kind == .treat {
            items[i].fading = true
            items[i].scale = 0.2
        }
        guard !interrupted else { return }
        hearts()
        if pose != .sleep && pose != .cuddle { Sounds.happy() }
        if pose == .sleep || pose == .cuddle {
            setPose(.idle)
        } else {
            // A little happy hop to finish.
            setPose(.happy)
            activity = .doing(item: nil, pose: .happy, until: time + 0.9)
        }
    }

    /// What the cat does when nothing is happening.
    private func chooseIdle() {
        nextIdleChoice = time + .random(in: 4...9)
        let roll = Double.random(in: 0..<1)
        let owned = items.filter { !$0.fading && $0.reward.kind != .treat }
        if roll < 0.35, let item = owned.randomElement() {
            goPlay(with: item, duration: .random(in: 2...3.5), running: false)
        } else if roll < 0.7 {
            activity = .going(item: nil, x: .random(in: 0.1...0.9), z: .random(in: 0.4...0.95),
                              then: .idle, duration: 0)
            setPose(.walk)
        } else if roll < 0.85 {
            setPose(.groom)
            activity = .doing(item: nil, pose: .groom, until: time + 2.5)
        } else {
            setPose(.sleep)
            activity = .doing(item: nil, pose: .sleep, until: time + 4)
        }
    }

    private func setPose(_ new: Pose) {
        guard new != pose else { return }
        pose = new
        poseStart = time
    }

    private func item(_ id: UUID?) -> Item? {
        guard let id else { return nil }
        return items.first { $0.id == id }
    }

    // MARK: - Particles

    /// Converts floor position to room points.
    func point(x: Double, z: Double) -> CGPoint {
        let floorTop = roomSize.height * 0.46
        let floorBottom = roomSize.height - 24
        return CGPoint(x: 30 + x * (roomSize.width - 60),
                       y: floorTop + z * (floorBottom - floorTop))
    }

    static func depthScale(_ z: Double) -> Double { 0.7 + 0.35 * z }

    /// Size of things at depth z, shrunk to fit small rooms (iPhone).
    func scale(atDepth z: Double) -> Double {
        let fit = min(Double(roomSize.height) / 620, Double(roomSize.width) / 420)
        // On iPhone keep the cat and toys big even though the room is small.
        let smallest = Theme.isPhone ? 0.75 : 0.45
        return Self.depthScale(z) * min(1, max(smallest, Theme.isPhone ? fit * 1.4 : fit))
    }

    private func catHead() -> CGPoint {
        let p = point(x: catX, z: catZ)
        return CGPoint(x: p.x + (facingRight ? 18 : -18), y: p.y - 110 * scale(atDepth: catZ) - jump)
    }

    private func floatText(_ text: String, size: Double) {
        let h = catHead()
        particles.append(Particle(text: text, x: h.x, y: h.y, vx: .random(in: -10...10), vy: -38,
                                  life: 1.4, size: size))
    }

    private func hearts() {
        let h = catHead()
        for _ in 0..<4 {
            particles.append(Particle(text: "❤️", x: h.x + .random(in: -20...20), y: h.y,
                                      vx: .random(in: -30...30), vy: .random(in: -70 ... -40),
                                      life: 1.3, size: .random(in: 14...22)))
        }
    }

    private func crumbs(atX x: Double, z: Double) {
        let p = point(x: x, z: z)
        particles.append(Particle(text: "•", x: p.x + .random(in: -8...8), y: p.y - 14,
                                  vx: .random(in: -40...40), vy: .random(in: -60 ... -20),
                                  life: 0.5, size: 10))
    }

    private func sparkle(atX x: Double, z: Double, text: String, count: Int) {
        let p = point(x: x, z: z)
        for _ in 0..<count {
            particles.append(Particle(text: text, x: p.x + .random(in: -30...30), y: p.y - 200,
                                      vx: .random(in: -20...20), vy: .random(in: 40...90),
                                      life: 1.0, size: .random(in: 12...20)))
        }
    }
}

private func fract(_ v: Double) -> Double { v - v.rounded(.down) }
