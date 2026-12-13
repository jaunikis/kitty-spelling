import SwiftUI

/// The never-ending progress: a jar that fills with golden stars, one for
/// every word ever spelled right. A full jar goes on the shelf and a new
/// one starts.
struct ProgressJarView: View {
    var total: Int
    static let jarSize = AppStore.jarSize

    @State private var bump = false

    private var fullJars: Int { total / Self.jarSize }
    private var inJar: Int { total % Self.jarSize }
    private var fill: Double { Double(inJar) / Double(Self.jarSize) }

    /// The jar's own text sizes. The whole jar is shrunk to fit the wall,
    /// so on iPhone the words are drawn extra large to stay readable.
    private func jarFont(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        .system(size: size * (Theme.isPhone ? 1.35 : 1), weight: weight, design: .rounded)
    }

    private static let ranks = ["Kitten Speller", "Curious Cat", "Clever Cat", "Spelling Tiger",
                                "Word Lion", "Super Speller", "Spelling Champion", "Word Wizard",
                                "Grand Master Speller"]

    private var rank: String { Self.ranks[min(fullJars, Self.ranks.count - 1)] }

    var body: some View {
        VStack(spacing: 10) {
            Text(rank)
                .font(jarFont(22, .heavy))
                .foregroundStyle(Theme.purple)

            ZStack {
                JarShape()
                    .fill(Color.white.opacity(0.7))
                TimelineView(.animation) { context in
                    let t = context.date.timeIntervalSinceReferenceDate
                    WaveShape(level: fill, phase: t * 2, amplitude: fill > 0 ? 5 : 0)
                        .fill(LinearGradient(colors: [Theme.gold, Color.orange.opacity(0.85)],
                                             startPoint: .top, endPoint: .bottom))
                        .overlay(stars(level: fill, time: t))
                        .clipShape(JarShape())
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: fill)
                }
                JarShape()
                    .stroke(Theme.ink.opacity(0.35), lineWidth: 5)
                VStack(spacing: 0) {
                    Text("\(total)")
                        .font(jarFont(44, .heavy))
                        .foregroundStyle(Theme.ink)
                        .contentTransition(.numericText())
                        .scaleEffect(bump ? 1.3 : 1)
                    Text("words right")
                        .font(jarFont(15, .bold))
                        .foregroundStyle(Theme.ink.opacity(0.7))
                }
                .offset(y: 18)
            }
            .frame(width: 150, height: 190)

            Text("\(Self.jarSize - inJar) more to fill the jar!")
                .font(jarFont(17, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.6))

            if fullJars > 0 { shelf }
        }
        .onChange(of: total) { _, _ in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) { bump = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                withAnimation(.spring) { bump = false }
            }
        }
    }

    private var shelf: some View {
        HStack(spacing: 4) {
            ForEach(0..<min(fullJars, 8), id: \.self) { _ in
                ZStack {
                    JarShape().fill(Theme.gold)
                    JarShape().stroke(Theme.ink.opacity(0.35), lineWidth: 2)
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white)
                        .offset(y: 3)
                }
                .frame(width: 22, height: 28)
            }
            if fullJars > 8 {
                Text("×\(fullJars)")
                    .font(jarFont(18, .heavy))
                    .foregroundStyle(Theme.ink)
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.brown.opacity(0.25)))
        .help("Full jars: \(fullJars)")
    }

    /// Little twinkling stars floating inside the golden part.
    private func stars(level: Double, time: Double) -> some View {
        GeometryReader { geo in
            let count = inJar
            ForEach(0..<count, id: \.self) { i in
                let seed = Double(i) * 12.9898
                let x: Double = (sin(seed) * 0.5 + 0.5) * 0.75 + 0.12
                let yInFill: Double = sin(seed * 1.7) * 0.5 + 0.5
                let y: Double = 1 - yInFill * level * 0.9 - 0.04
                let twinkle: Double = 0.6 + 0.4 * sin(time * 3 + seed)
                Image(systemName: "star.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(twinkle))
                    .position(x: Double(geo.size.width) * x, y: Double(geo.size.height) * y)
            }
        }
    }
}

/// A jar: narrow neck, wide rounded body.
struct JarShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let neckW = r.width * 0.55
        let neckH = r.height * 0.12
        let neckX = r.midX - neckW / 2
        p.addRoundedRect(in: CGRect(x: neckX, y: r.minY, width: neckW, height: neckH),
                         cornerSize: CGSize(width: 6, height: 6))
        let body = CGRect(x: r.minX, y: r.minY + neckH, width: r.width, height: r.height - neckH)
        p.addRoundedRect(in: body, cornerSize: CGSize(width: r.width * 0.28, height: r.width * 0.28),
                         style: .continuous)
        return p
    }
}

/// The wavy surface of the golden filling.
struct WaveShape: Shape {
    var level: Double
    var phase: Double
    var amplitude: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in r: CGRect) -> Path {
        var p = Path()
        let baseY = Double(r.maxY) - Double(r.height) * level
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        for x in stride(from: Double(r.minX), through: Double(r.maxX), by: 2) {
            let rel = (x - Double(r.minX)) / Double(r.width)
            let y = baseY + sin(rel * .pi * 2 + phase) * amplitude
            p.addLine(to: CGPoint(x: x, y: y))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
