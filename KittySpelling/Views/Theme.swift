import SwiftUI
#if os(iOS)
import UIKit
#endif

enum Theme {
    /// Everything is drawn a bit smaller on iPhone.
    static let scale: CGFloat = {
        #if os(iOS)
        let phone = MainActor.assumeIsolated { UIDevice.current.userInterfaceIdiom == .phone }
        return phone ? 0.6 : 1
        #else
        return 1
        #endif
    }()

    static var isPhone: Bool { scale < 1 }

    /// Scales a size for the current device.
    static func s(_ v: CGFloat) -> CGFloat { v * scale }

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
        .system(size: size * scale, weight: weight, design: .rounded)
    }
}

/// A big, chunky, friendly button.
struct BigButtonStyle: ButtonStyle {
    var color: Color = Theme.purple

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(30))
            .foregroundStyle(.white)
            .padding(.horizontal, Theme.s(36))
            .padding(.vertical, Theme.s(16))
            .background(
                RoundedRectangle(cornerRadius: Theme.s(24), style: .continuous)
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
            .padding(Theme.s(32))
            .background(
                RoundedRectangle(cornerRadius: Theme.s(36), style: .continuous)
                    .fill(Theme.card)
                    .shadow(color: .black.opacity(0.08), radius: 18, y: 8))
    }
}
