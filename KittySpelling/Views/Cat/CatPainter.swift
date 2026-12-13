import SwiftUI

/// Draws the cat: a round, big-headed orange kitten, facing right.
/// (0, 0) is the middle of its feet; up is negative y. About 100 × 130 points.
struct CatPainter {
    var pose: CatRoom.Pose
    /// Seconds since this pose started.
    var t: Double
    /// Seconds since the app started (for blinking and the tail).
    var time: Double

    var palette: CatPalette = .forLevel(1)

    private var fur: Color { palette.fur }
    private var furDark: Color { palette.furDark }
    private var cream: Color { palette.cream }
    private let pink = Color(red: 1.00, green: 0.62, blue: 0.70)
    private let ink = Color(red: 0.22, green: 0.16, blue: 0.20)

    func paint(_ c: inout GraphicsContext) {
        let sleeping = pose == .sleep || pose == .cuddle
        var g = c
        if sleeping {
            // Lie down: squash a little and breathe slowly.
            g.scaleBy(x: 1.08, y: 0.78 + 0.02 * sin(t * 2.5))
        }
        if pose == .scratch {
            g.rotate(by: .degrees(-6))
        }
        if pose == .held {
            // Dangling when picked up: swing gently, stretch a bit.
            g.rotate(by: .degrees(sin(time * 4) * 7))
            g.scaleBy(x: 0.95, y: 1.08)
        }

        drawTail(&g, sleeping: sleeping)
        drawBody(&g)
        drawBackPaws(&g, sleeping: sleeping)
        drawHead(&g, sleeping: sleeping)
        drawFrontPaws(&g, sleeping: sleeping)
        if pose == .cuddle {
            g.drawGlyph("🧸", size: 34, at: CGPoint(x: 6, y: -30))
        }
    }

    // MARK: - Parts

    private func drawTail(_ c: inout GraphicsContext, sleeping: Bool) {
        let speed: Double = pose == .happy || pose == .chase || pose == .bat || pose == .held ? 9 : 2.2
        let sway = sin(time * speed) * (sleeping ? 4 : 14)
        let tail = Path { p in
            p.move(to: CGPoint(x: -26, y: -20))
            if sleeping {
                p.addQuadCurve(to: CGPoint(x: 30 + sway * 0.3, y: -4),
                               control: CGPoint(x: -10, y: 4))
            } else {
                p.addQuadCurve(to: CGPoint(x: -46 + sway, y: -86),
                               control: CGPoint(x: -70, y: -30))
            }
        }
        c.stroke(tail, with: .color(fur), style: StrokeStyle(lineWidth: 12, lineCap: .round))
        // Darker stripes on the tail
        c.stroke(tail, with: .color(furDark),
                 style: StrokeStyle(lineWidth: 12, lineCap: .butt, dash: [5, 9], dashPhase: 3))
    }

    private func drawBody(_ c: inout GraphicsContext) {
        c.fill(Path(ellipseIn: CGRect(x: -34, y: -60, width: 68, height: 58)), with: .color(fur))
        c.fill(Path(ellipseIn: CGRect(x: -17, y: -48, width: 34, height: 38)), with: .color(cream))
        // back stripes
        for i in 0..<3 {
            let y = -50 + Double(i) * 10
            c.stroke(Path { p in
                p.move(to: CGPoint(x: -33, y: y)); p.addLine(to: CGPoint(x: -24, y: y + 2))
            }, with: .color(furDark), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
        }
    }

    private func drawBackPaws(_ c: inout GraphicsContext, sleeping: Bool) {
        let step = walkCycle
        c.fill(Path(ellipseIn: CGRect(x: -36, y: -12 - max(0, step) * 5, width: 22, height: 12)), with: .color(fur))
        if !sleeping {
            c.fill(Path(ellipseIn: CGRect(x: 14, y: -12 - max(0, -step) * 5, width: 22, height: 12)), with: .color(fur))
        }
    }

    private func drawFrontPaws(_ c: inout GraphicsContext, sleeping: Bool) {
        let step = walkCycle
        var left = CGPoint(x: -12, y: -6 - max(0, -step) * 6)
        var right = CGPoint(x: 12, y: -6 - max(0, step) * 6)

        switch pose {
        case .bat:
            // Swat swat!
            let swing = sin(t * 12)
            right = CGPoint(x: 30 + swing * 10, y: -34 - abs(swing) * 14)
        case .scratch:
            let a = sin(t * 14)
            left = CGPoint(x: 18, y: -56 + a * 10)
            right = CGPoint(x: 30, y: -56 - a * 10)
        case .groom:
            right = CGPoint(x: 6, y: -66 + sin(t * 8) * 3)
        case .chase:
            let reach = abs(sin(t * 9))
            left = CGPoint(x: 18 + reach * 10, y: -20 - reach * 8)
            right = CGPoint(x: 28 + reach * 10, y: -18 - reach * 8)
        case .happy:
            left = CGPoint(x: -22, y: -44)
            right = CGPoint(x: 22, y: -44)
        case .sleep, .cuddle:
            left = CGPoint(x: -10, y: -4)
            right = CGPoint(x: 10, y: -4)
        case .held:
            let swing = sin(time * 6) * 3
            left = CGPoint(x: -14, y: 2 + swing)
            right = CGPoint(x: 14, y: 2 - swing)
        default:
            break
        }
        for paw in [left, right] {
            c.fill(Path(ellipseIn: CGRect(x: paw.x - 9, y: paw.y - 6, width: 18, height: 12)), with: .color(cream))
            c.stroke(Path(ellipseIn: CGRect(x: paw.x - 9, y: paw.y - 6, width: 18, height: 12)),
                     with: .color(furDark.opacity(0.5)), lineWidth: 1)
        }
    }

    private func drawHead(_ c: inout GraphicsContext, sleeping: Bool) {
        var h = c
        var headY: Double = -84
        switch pose {
        case .eat: headY += 10 + abs(sin(t * 9)) * 4
        case .sniff: headY += 6 + sin(t * 10) * 1.5
        case .walk, .run: headY += abs(walkCycle) * 2
        default: break
        }
        h.translateBy(x: 4, y: headY)
        if pose == .eat || pose == .sniff { h.rotate(by: .degrees(10)) }
        if pose == .idle { h.rotate(by: .degrees(sin(time * 0.7) * 4)) }
        if pose == .petted {
            // Leans into the hand, rubbing side to side.
            h.translateBy(x: 0, y: 4)
            h.rotate(by: .degrees(sin(t * 6) * 9))
        }

        // Ears
        for side in [-1.0, 1.0] {
            let wiggle = (pose == .idle && Int(time) % 7 == 0) ? sin(time * 30) * 2 : 0
            let ear = Path { p in
                p.move(to: CGPoint(x: side * 38, y: -6))
                p.addLine(to: CGPoint(x: side * 30 + wiggle, y: -46))
                p.addLine(to: CGPoint(x: side * 10, y: -26))
                p.closeSubpath()
            }
            h.fill(ear, with: .color(fur))
            let inner = Path { p in
                p.move(to: CGPoint(x: side * 32, y: -12))
                p.addLine(to: CGPoint(x: side * 28 + wiggle, y: -36))
                p.addLine(to: CGPoint(x: side * 16, y: -24))
                p.closeSubpath()
            }
            h.fill(inner, with: .color(pink))
        }

        // Head
        h.fill(Path(ellipseIn: CGRect(x: -44, y: -34, width: 88, height: 68)), with: .color(fur))
        // Forehead stripes
        for (x, len) in [(-9.0, 12.0), (0.0, 15.0), (9.0, 12.0)] {
            h.fill(Path(roundedRect: CGRect(x: x - 2, y: -33, width: 4, height: len), cornerRadius: 2),
                   with: .color(furDark))
        }
        // Muzzle
        h.fill(Path(ellipseIn: CGRect(x: -16, y: 2, width: 32, height: 22)), with: .color(cream))
        // Cheeks
        h.fill(Path(ellipseIn: CGRect(x: -36, y: 4, width: 14, height: 9)), with: .color(pink.opacity(0.6)))
        h.fill(Path(ellipseIn: CGRect(x: 22, y: 4, width: 14, height: 9)), with: .color(pink.opacity(0.6)))

        drawEyes(&h, sleeping: sleeping)

        // Nose
        h.fill(Path { p in
            p.move(to: CGPoint(x: -4, y: 6)); p.addLine(to: CGPoint(x: 4, y: 6))
            p.addLine(to: CGPoint(x: 0, y: 11)); p.closeSubpath()
        }, with: .color(pink))

        // Mouth
        if pose == .eat && sin(t * 18) > 0 {
            h.fill(Path(ellipseIn: CGRect(x: -5, y: 12, width: 10, height: 8)), with: .color(Color(red: 0.6, green: 0.2, blue: 0.3)))
        } else if pose == .happy {
            h.fill(Path { p in
                p.move(to: CGPoint(x: -6, y: 13))
                p.addQuadCurve(to: CGPoint(x: 6, y: 13), control: CGPoint(x: 0, y: 22))
                p.closeSubpath()
            }, with: .color(Color(red: 0.6, green: 0.2, blue: 0.3)))
        } else {
            h.stroke(Path { p in
                p.move(to: CGPoint(x: 0, y: 11))
                p.addQuadCurve(to: CGPoint(x: -6, y: 15), control: CGPoint(x: -1, y: 15))
                p.move(to: CGPoint(x: 0, y: 11))
                p.addQuadCurve(to: CGPoint(x: 6, y: 15), control: CGPoint(x: 1, y: 15))
            }, with: .color(ink), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        }

        // Whiskers
        let whisk = Path { p in
            for side in [-1.0, 1.0] {
                p.move(to: CGPoint(x: side * 18, y: 9)); p.addLine(to: CGPoint(x: side * 46, y: 4))
                p.move(to: CGPoint(x: side * 18, y: 13)); p.addLine(to: CGPoint(x: side * 46, y: 15))
            }
        }
        h.stroke(whisk, with: .color(palette.whisker.opacity(0.5)), lineWidth: 1.2)
    }

    private func drawEyes(_ h: inout GraphicsContext, sleeping: Bool) {
        let closedHappy = pose == .happy || pose == .groom || pose == .eat || pose == .petted
        let blink = blinkAmount
        for x in [-17.0, 17.0] {
            if sleeping {
                h.stroke(Path { p in
                    p.move(to: CGPoint(x: x - 7, y: -6))
                    p.addQuadCurve(to: CGPoint(x: x + 7, y: -6), control: CGPoint(x: x, y: 0))
                }, with: .color(palette.whisker), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            } else if closedHappy {
                h.stroke(Path { p in
                    p.move(to: CGPoint(x: x - 7, y: -3))
                    p.addQuadCurve(to: CGPoint(x: x + 7, y: -3), control: CGPoint(x: x, y: -12))
                }, with: .color(palette.whisker), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
            } else {
                let height = 18 * (1 - blink) + 2
                h.fill(Path(ellipseIn: CGRect(x: x - 7, y: -6 - height / 2, width: 14, height: height)),
                       with: .color(palette.eye))
                if height > 8 {
                    // pupil
                    h.fill(Path(ellipseIn: CGRect(x: x - 3.5, y: -6 - height / 2 + 3, width: 7, height: height - 6)),
                           with: .color(ink))
                }
                if blink < 0.5 {
                    h.fill(Path(ellipseIn: CGRect(x: x - 1, y: -12, width: 5, height: 5)), with: .color(.white))
                    h.fill(Path(ellipseIn: CGRect(x: x - 4, y: -3, width: 2.5, height: 2.5)), with: .color(.white))
                }
            }
        }
    }

    // MARK: - Timing helpers

    /// −1…1 while walking or running, 0 otherwise.
    private var walkCycle: Double {
        switch pose {
        case .walk: return sin(t * 10)
        case .run: return sin(t * 16)
        default: return 0
        }
    }

    /// 0 = eyes open, 1 = shut. A quick blink every few seconds.
    private var blinkAmount: Double {
        let cycle = time.truncatingRemainder(dividingBy: 3.7)
        guard cycle < 0.16 else { return 0 }
        return sin(cycle / 0.16 * .pi)
    }
}
