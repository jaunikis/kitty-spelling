import SwiftUI

/// Placeholder for the cat's room. Step 2 replaces this with the animated
/// SpriteKit cat, its treats, toys and furniture.
struct CatCornerView: View {
    /// Goes up by one each time a word is spelled right.
    var happyTick: Int

    @State private var hop = false

    var body: some View {
        VStack(spacing: 6) {
            Text("🐱")
                .font(.system(size: 110))
                .offset(y: hop ? -30 : 0)
                .rotationEffect(.degrees(hop ? -8 : 0))
            Text("Your cat is watching!")
                .font(Theme.font(17, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.6))
        }
        .onChange(of: happyTick) { _, _ in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.45)) { hop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { hop = false }
            }
        }
    }
}
