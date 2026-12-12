import SwiftUI

/// The cat's colours. Each level has its own coat.
struct CatPalette {
    var name: String
    var fur: Color
    var furDark: Color
    var cream: Color
    var eye: Color
    var whisker: Color

    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(red: r, green: g, blue: b) }
    private static let ink = rgb(0.22, 0.16, 0.20)

    static let all: [CatPalette] = [
        .init(name: "Ginger", fur: rgb(1.00, 0.70, 0.38), furDark: rgb(0.93, 0.52, 0.22),
              cream: rgb(1.00, 0.94, 0.84), eye: ink, whisker: ink),
        .init(name: "Silver", fur: rgb(0.72, 0.74, 0.80), furDark: rgb(0.50, 0.52, 0.60),
              cream: rgb(0.96, 0.96, 0.98), eye: rgb(0.20, 0.45, 0.30), whisker: ink),
        .init(name: "Midnight", fur: rgb(0.30, 0.29, 0.35), furDark: rgb(0.20, 0.19, 0.24),
              cream: rgb(0.97, 0.97, 0.97), eye: rgb(0.45, 0.80, 0.35), whisker: rgb(0.9, 0.9, 0.9)),
        .init(name: "Cocoa", fur: rgb(0.66, 0.48, 0.34), furDark: rgb(0.47, 0.32, 0.21),
              cream: rgb(0.97, 0.89, 0.79), eye: ink, whisker: ink),
        .init(name: "Snowball", fur: rgb(0.99, 0.98, 0.96), furDark: rgb(0.86, 0.84, 0.82),
              cream: rgb(1.00, 0.93, 0.93), eye: rgb(0.25, 0.50, 0.90), whisker: ink),
        .init(name: "Golden", fur: rgb(1.00, 0.84, 0.40), furDark: rgb(0.90, 0.62, 0.20),
              cream: rgb(1.00, 0.96, 0.84), eye: ink, whisker: ink),
        .init(name: "Lavender", fur: rgb(0.80, 0.70, 0.96), furDark: rgb(0.62, 0.50, 0.86),
              cream: rgb(0.97, 0.94, 1.00), eye: ink, whisker: ink),
        .init(name: "Mint", fur: rgb(0.62, 0.88, 0.80), furDark: rgb(0.40, 0.72, 0.64),
              cream: rgb(0.94, 1.00, 0.97), eye: ink, whisker: ink),
        .init(name: "Bubblegum", fur: rgb(1.00, 0.74, 0.84), furDark: rgb(0.93, 0.52, 0.68),
              cream: rgb(1.00, 0.95, 0.97), eye: ink, whisker: ink),
        .init(name: "Sky", fur: rgb(0.62, 0.80, 1.00), furDark: rgb(0.42, 0.62, 0.92),
              cream: rgb(0.94, 0.97, 1.00), eye: ink, whisker: ink),
    ]

    /// Level 1 is ginger; after the last colour it starts again.
    static func forLevel(_ level: Int) -> CatPalette {
        all[(max(level, 1) - 1) % all.count]
    }
}
