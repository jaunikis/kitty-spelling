import SwiftUI

/// Draws the cat's room every frame.
struct CatRoomView: View {
    let room: CatRoom
    @State private var dragging = false

    /// Every emoji and little word the room can show. They are drawn once
    /// as Canvas symbols and then reused every frame, which is far cheaper
    /// than laying out text 30 times a second (matters on older Macs).
    static let glyphs: [String] = {
        var list = RewardItem.all.compactMap { item -> String? in
            if case .emoji(let e) = item.look { return e }
            return nil
        }
        list += ["🫳", "✨", "❤️", "🎉", "⭐️", "🎊", "💖", "nom", "z", "♪", "•", "♥"]
        return Array(Set(list)).sorted()
    }()

    /// Point size each symbol is rendered at; painters scale from this.
    static let glyphSize: CGFloat = 64

    var body: some View {
        // 30 frames a second is plenty for the cat and much lighter than 60.
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { context, size in
                room.roomSize = size
                room.step(to: timeline.date)
                RoomPainter(room: room, size: size).paint(&context)
            } symbols: {
                ForEach(Self.glyphs, id: \.self) { g in
                    Text(g)
                        .font(.system(size: Self.glyphSize, weight: .heavy, design: .rounded))
                        .foregroundStyle(g == "♥" ? Color.white : Color(red: 0.45, green: 0.35, blue: 0.7))
                        .tag(g)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(coordinateSpace: .local) { location in
            if room.isOnCat(location) { room.pet() }
        }
        .gesture(
            // Drag the cat, its toys, treats and furniture around.
            DragGesture(minimumDistance: 6, coordinateSpace: .local)
                .onChanged { value in
                    if !dragging {
                        dragging = true
                        room.beginDrag(at: value.startLocation)
                    }
                    room.drag(to: value.location)
                }
                .onEnded { _ in
                    dragging = false
                    room.endDrag()
                }
        )
    }
}

extension GraphicsContext {
    /// Draws one of the room's pre-rendered glyphs at a given point size.
    func drawGlyph(_ glyph: String, size: CGFloat, at point: CGPoint, anchor: UnitPoint = .center) {
        guard let symbol = resolveSymbol(id: glyph) else { return }
        var c = self
        c.translateBy(x: point.x, y: point.y)
        let k = size / CatRoomView.glyphSize
        c.scaleBy(x: k, y: k)
        c.draw(symbol, at: .zero, anchor: anchor)
    }
}

private struct RoomPainter {
    let room: CatRoom
    let size: CGSize

    private var floorTop: CGFloat { size.height * 0.46 }

    func paint(_ ctx: inout GraphicsContext) {
        drawWall(&ctx)
        drawFloor(&ctx)

        // Everything on the floor, back to front.
        enum Thing { case item(CatRoom.Item), cat }
        var things: [(z: Double, thing: Thing)] = room.items.map { (z: $0.z, thing: Thing.item($0)) }
        things.append((z: room.catZ + 0.001, thing: Thing.cat))
        for entry in things.sorted(by: { $0.z < $1.z }) {
            switch entry.thing {
            case .item(let item): drawItem(item, &ctx)
            case .cat: drawCat(&ctx)
            }
        }

        for p in room.particles {
            let fade = max(0, 1 - p.age / p.life)
            var c = ctx
            c.opacity = fade
            c.drawGlyph(p.text, size: p.size, at: CGPoint(x: p.x, y: p.y))
        }
    }

    // MARK: - Room

    private func drawWall(_ ctx: inout GraphicsContext) {
        let wall = CGRect(x: 0, y: 0, width: size.width, height: floorTop)
        ctx.fill(Path(wall), with: .linearGradient(
            Gradient(colors: [Color(red: 1.0, green: 0.93, blue: 0.86), Color(red: 1.0, green: 0.87, blue: 0.84)]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: floorTop)))
        // Polka dots
        var y: CGFloat = 20
        var row = 0
        while y < floorTop - 10 {
            var x: CGFloat = row % 2 == 0 ? 20 : 45
            while x < size.width {
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 7, height: 7)),
                         with: .color(Color.white.opacity(0.55)))
                x += 50
            }
            y += 34
            row += 1
        }
        // Window with sky
        let win = CGRect(x: 26, y: min(34, floorTop * 0.18), width: min(140, size.width * 0.36),
                         height: min(110, floorTop * 0.55))
        ctx.fill(Path(roundedRect: win.insetBy(dx: -8, dy: -8), cornerRadius: 14),
                 with: .color(Color(red: 0.98, green: 0.98, blue: 1.0)))
        ctx.fill(Path(roundedRect: win, cornerRadius: 8), with: .linearGradient(
            Gradient(colors: [Color(red: 0.55, green: 0.80, blue: 1.0), Color(red: 0.80, green: 0.93, blue: 1.0)]),
            startPoint: CGPoint(x: 0, y: win.minY), endPoint: CGPoint(x: 0, y: win.maxY)))
        let cloudX = win.minX + CGFloat((room.time * 6).truncatingRemainder(dividingBy: Double(win.width + 60))) - 30
        var clipped = ctx
        clipped.clip(to: Path(roundedRect: win, cornerRadius: 8))
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(0, 0, 14), (14, -6, 16), (28, 0, 13)]
        for (dx, dy, r) in puffs {
            clipped.fill(Path(ellipseIn: CGRect(x: cloudX + dx - r, y: win.minY + 40 + dy - r,
                                                width: r * 2, height: r * 2)),
                         with: .color(.white))
        }
        ctx.stroke(Path { p in
            p.move(to: CGPoint(x: win.midX, y: win.minY)); p.addLine(to: CGPoint(x: win.midX, y: win.maxY))
            p.move(to: CGPoint(x: win.minX, y: win.midY)); p.addLine(to: CGPoint(x: win.maxX, y: win.midY))
        }, with: .color(Color(red: 0.98, green: 0.98, blue: 1.0)), lineWidth: 6)
        // Skirting board
        ctx.fill(Path(CGRect(x: 0, y: floorTop - 10, width: size.width, height: 10)),
                 with: .color(Color(red: 0.95, green: 0.80, blue: 0.70)))
    }

    private func drawFloor(_ ctx: inout GraphicsContext) {
        let floor = CGRect(x: 0, y: floorTop, width: size.width, height: size.height - floorTop)
        ctx.fill(Path(floor), with: .color(Color(red: 0.93, green: 0.78, blue: 0.60)))
        var y = floorTop + 16
        var gap: CGFloat = 16
        while y < size.height {
            ctx.stroke(Path { p in
                p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: size.width, y: y))
            }, with: .color(Color(red: 0.85, green: 0.68, blue: 0.50)), lineWidth: 1.5)
            gap *= 1.18
            y += gap
        }
        // Round rug in the middle
        let center = room.point(x: 0.5, z: 0.7)
        let rug = CGRect(x: center.x - size.width * 0.32, y: center.y - 34, width: size.width * 0.64, height: 68)
        ctx.fill(Path(ellipseIn: rug), with: .color(Color(red: 0.75, green: 0.70, blue: 0.98)))
        ctx.stroke(Path(ellipseIn: rug.insetBy(dx: 10, dy: 7)),
                   with: .color(.white.opacity(0.6)),
                   style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
    }

    // MARK: - Items

    private func drawItem(_ item: CatRoom.Item, _ ctx: inout GraphicsContext) {
        let base = room.point(x: item.x, z: item.z)
        let s = room.scale(atDepth: item.z) * item.scale
        var c = ctx
        c.opacity = item.opacity
        // Shadow
        let shadowW = (item.isFurniture ? 90 : 34) * s * max(0.4, 1 - item.height / 300)
        c.fill(Path(ellipseIn: CGRect(x: base.x - shadowW / 2, y: base.y - 5 * s, width: shadowW, height: 10 * s)),
               with: .color(.black.opacity(0.12)))
        c.translateBy(x: base.x, y: base.y - item.height)
        c.scaleBy(x: s, y: s)
        if item.wobble > 0 {
            c.rotate(by: .radians(sin(room.time * 22) * 0.35 * item.wobble))
        }
        switch item.reward.look {
        case .emoji(let e):
            let big = item.isFurniture ? 70.0 : 40.0
            c.drawGlyph(e, size: big, at: .zero, anchor: .bottom)
        case .catHouse: drawHouse(&c)
        case .scratchPost: drawScratchPost(&c)
        case .scratchPad: drawScratchPad(&c)
        case .cushion: drawCushion(&c)
        case .catTree: drawCatTree(&c)
        }
    }

    private func drawHouse(_ c: inout GraphicsContext) {
        c.fill(Path(roundedRect: CGRect(x: -46, y: -72, width: 92, height: 72), cornerRadius: 6),
               with: .color(Color(red: 1.0, green: 0.72, blue: 0.78)))
        c.fill(Path { p in
            p.move(to: CGPoint(x: -58, y: -68)); p.addLine(to: CGPoint(x: 0, y: -116))
            p.addLine(to: CGPoint(x: 58, y: -68)); p.closeSubpath()
        }, with: .color(Color(red: 0.80, green: 0.36, blue: 0.42)))
        c.fill(Path { p in
            p.addRect(CGRect(x: -20, y: -36, width: 40, height: 36))
            p.addEllipse(in: CGRect(x: -20, y: -56, width: 40, height: 40))
        }, with: .color(Color(red: 0.35, green: 0.22, blue: 0.35)))
        c.drawGlyph("♥", size: 16, at: CGPoint(x: 0, y: -88))
    }

    private func drawScratchPost(_ c: inout GraphicsContext) {
        let beige = Color(red: 0.96, green: 0.90, blue: 0.80)
        c.fill(Path(roundedRect: CGRect(x: -38, y: -14, width: 76, height: 14), cornerRadius: 5), with: .color(beige))
        c.fill(Path(CGRect(x: -11, y: -112, width: 22, height: 100)), with: .color(Color(red: 0.85, green: 0.70, blue: 0.48)))
        var y: CGFloat = -108
        while y < -16 {
            c.stroke(Path { p in p.move(to: CGPoint(x: -11, y: y)); p.addLine(to: CGPoint(x: 11, y: y + 3)) },
                     with: .color(Color(red: 0.70, green: 0.55, blue: 0.35)), lineWidth: 2)
            y += 6
        }
        c.fill(Path(roundedRect: CGRect(x: -30, y: -122, width: 60, height: 12), cornerRadius: 5), with: .color(beige))
        let swing = sin(room.time * 2.5) * 6
        c.stroke(Path { p in p.move(to: CGPoint(x: 24, y: -112)); p.addLine(to: CGPoint(x: 24 + swing, y: -80)) },
                 with: .color(.gray), lineWidth: 1.5)
        c.fill(Path(ellipseIn: CGRect(x: 18 + swing, y: -82, width: 12, height: 12)), with: .color(Color(red: 1.0, green: 0.45, blue: 0.55)))
    }

    private func drawScratchPad(_ c: inout GraphicsContext) {
        c.fill(Path(roundedRect: CGRect(x: -50, y: -16, width: 100, height: 16), cornerRadius: 4),
               with: .color(Color(red: 0.82, green: 0.65, blue: 0.45)))
        var x: CGFloat = -46
        while x < 48 {
            c.stroke(Path { p in p.move(to: CGPoint(x: x, y: -14)); p.addLine(to: CGPoint(x: x, y: -2)) },
                     with: .color(Color(red: 0.68, green: 0.50, blue: 0.32)), lineWidth: 1.2)
            x += 5
        }
    }

    private func drawCushion(_ c: inout GraphicsContext) {
        c.fill(Path(ellipseIn: CGRect(x: -50, y: -30, width: 100, height: 32)), with: .color(Color(red: 0.55, green: 0.75, blue: 0.98)))
        c.fill(Path(ellipseIn: CGRect(x: -38, y: -28, width: 76, height: 20)), with: .color(Color(red: 0.72, green: 0.86, blue: 1.0)))
        c.fill(Path(ellipseIn: CGRect(x: -4, y: -21, width: 8, height: 6)), with: .color(Color(red: 0.40, green: 0.60, blue: 0.90)))
    }

    private func drawCatTree(_ c: inout GraphicsContext) {
        let post = Color(red: 0.85, green: 0.70, blue: 0.48)
        let pad = Color(red: 0.62, green: 0.82, blue: 0.70)
        c.fill(Path(roundedRect: CGRect(x: -46, y: -14, width: 92, height: 14), cornerRadius: 5), with: .color(pad))
        c.fill(Path(CGRect(x: -26, y: -160, width: 16, height: 150)), with: .color(post))
        c.fill(Path(CGRect(x: 14, y: -100, width: 16, height: 90)), with: .color(post))
        c.fill(Path(roundedRect: CGRect(x: -2, y: -108, width: 46, height: 12), cornerRadius: 5), with: .color(pad))
        c.fill(Path(roundedRect: CGRect(x: -44, y: -170, width: 52, height: 14), cornerRadius: 6), with: .color(pad))
        c.fill(Path(ellipseIn: CGRect(x: -34, y: -186, width: 32, height: 18)), with: .color(pad.opacity(0.8)))
    }

    // MARK: - Cat

    private func drawCat(_ ctx: inout GraphicsContext) {
        let base = room.point(x: room.catX, z: room.catZ)
        let s = room.scale(atDepth: room.catZ)
        // Shadow stays on the floor when jumping
        let shadow = 76 * s * max(0.5, 1 - room.jump / 60)
        ctx.fill(Path(ellipseIn: CGRect(x: base.x - shadow / 2, y: base.y - 6 * s, width: shadow, height: 12 * s)),
                 with: .color(.black.opacity(0.13)))
        var c = ctx
        c.translateBy(x: base.x, y: base.y - room.jump)
        c.scaleBy(x: room.facingRight ? s : -s, y: s)
        CatPainter(pose: room.pose, t: room.time - room.poseStart, time: room.time,
                   palette: room.palette).paint(&c)
        if room.pose == .petted {
            // A hand stroking the cat's head.
            let t = room.time - room.poseStart
            let hand = CGPoint(x: base.x + sin(t * 6) * 22 * s, y: base.y - room.jump - 150 * s - abs(cos(t * 6)) * 6 * s)
            ctx.drawGlyph("🫳", size: 54 * s, at: hand)
        }
    }
}
