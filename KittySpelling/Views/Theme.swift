import SwiftUI

enum Theme {
    static let ink = Color(red: 0.20, green: 0.18, blue: 0.35)
    static let purple = Color(red: 0.55, green: 0.40, blue: 0.95)
    static let pink = Color(red: 1.00, green: 0.55, blue: 0.70)
    static let green = Color(red: 0.18, green: 0.72, blue: 0.38)
    static let red = Color(red: 0.92, green: 0.30, blue: 0.32)
    static let gold = Color(red: 1.00, green: 0.78, blue: 0.20)
    static let card = Color.white.opacity(0.85)

    static let background = LinearGradient(
        colors: [Color(red: 1.00, green: 0.95, blue: 0.88),
                 Color(red: 0.93, green: 0.90, blue: 1.00)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static func font(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

/// A big, chunky, friendly button.
struct BigButtonStyle: ButtonStyle {
    var color: Color = Theme.purple

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(30))
            .foregroundStyle(.white)
            .padding(.horizontal, 36)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(color)
                    .shadow(color: color.opacity(0.4), radius: configuration.isPressed ? 2 : 8,
                            y: configuration.isPressed ? 1 : 5))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// White rounded panel used behind each screen's content.
struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(32)
            .background(
                RoundedRectangle(cornerRadius: 36, style: .continuous)
                    .fill(Theme.card)
                    .shadow(color: .black.opacity(0.08), radius: 18, y: 8))
    }
}
