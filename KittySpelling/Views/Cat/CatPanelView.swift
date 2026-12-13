import SwiftUI

/// One reward handed to the cat. A new `id` each time, even for the same item.
struct RewardEvent: Equatable {
    let id = UUID()
    let item: RewardItem
    /// Set when this correct word filled the jar: the cat's new level.
    var levelUp: Int? = nil
}

/// The right-hand side of the window: the cat's room, with the star jar
/// on the wall and a little banner naming each new reward.
struct CatPanelView: View {
    var reward: RewardEvent?
    var totalCorrect: Int
    var ownedItemIDs: [String]
    var level: Int

    @State private var room: CatRoom?
    @State private var banner: RewardEvent?
    @State private var levelUpShown: Int?

    var body: some View {
        GeometryReader { geo in
            let wallHeight = geo.size.height * 0.46
            ZStack(alignment: .top) {
                if let room {
                    CatRoomView(room: room)
                }

                levelBadge
                    .allowsHitTesting(false)
                    .padding(.top, Theme.s(16))
                    .padding(.leading, Theme.s(16))
                    .frame(maxWidth: .infinity, alignment: .topLeading)

                ProgressJarView(total: totalCorrect)
                    .allowsHitTesting(false)
                    // On iPhone the jar may reach down over the floor a little, so it stays readable.
                    .scaleEffect(min(0.72, wallHeight * (Theme.isPhone ? 1.05 : 0.9) / 290), anchor: .topTrailing)
                    .padding(.top, Theme.s(14))
                    .padding(.trailing, Theme.s(16))
                    .frame(maxWidth: .infinity, alignment: .topTrailing)

                if let banner {
                    Text("\(bannerText(banner.item))")
                        .font(Theme.font(Theme.isPhone ? 34 : 24, .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, Theme.s(20))
                        .padding(.vertical, Theme.s(10))
                        .background(Capsule().fill(Theme.purple).shadow(radius: 6, y: 3))
                        .padding(.top, wallHeight - Theme.s(30))
                        .allowsHitTesting(false)
                        .transition(.scale.combined(with: .opacity))
                        .id(banner.id)
                }
            }
        }
        .overlay {
            if let lvl = levelUpShown {
                VStack(spacing: 6) {
                    Text("LEVEL UP!")
                        .font(Theme.font(44, .black))
                        .foregroundStyle(Theme.gold)
                        .shadow(color: .black.opacity(0.25), radius: 0, x: 2, y: 3)
                    Text("Your cat is now level \(lvl)")
                        .font(Theme.font(24, .heavy))
                        .foregroundStyle(.white)
                    Text("New coat: \(CatPalette.forLevel(lvl).name)")
                        .font(Theme.font(20, .bold))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(24)
                .background(RoundedRectangle(cornerRadius: 28).fill(Theme.purple.opacity(0.92)))
                .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .onAppear {
            if room == nil { room = CatRoom(ownedItemIDs: ownedItemIDs, level: level) }
        }
        .onReceive(NotificationCenter.default.publisher(for: .kittyProgressRestored)) { _ in
            // A backup was restored: show that cat, level and room.
            DispatchQueue.main.async {
                room = CatRoom(ownedItemIDs: ownedItemIDs, level: level)
            }
        }
        .onChange(of: reward) { _, event in
            guard let event else { return }
            var rewardDelay = 0.7
            if let newLevel = event.levelUp {
                // Jar full! Clear the room, new coat, party — then the reward.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    room?.levelUp(to: newLevel)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { levelUpShown = newLevel }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4.2) {
                    withAnimation(.easeOut(duration: 0.4)) { levelUpShown = nil }
                }
                rewardDelay = 4.0
            }
            // A short pause after the "correct!" sound before the reward arrives.
            DispatchQueue.main.asyncAfter(deadline: .now() + rewardDelay) {
                room?.give(event.item)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { banner = event }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + rewardDelay + 2.2) {
                if banner?.id == event.id {
                    withAnimation(.easeOut(duration: 0.3)) { banner = nil }
                }
            }
        }
    }

    private var levelBadge: some View {
        let shown = levelUpShown ?? level
        return HStack(spacing: 6) {
            Image(systemName: "pawprint.fill")
            Text("Level \(shown)")
        }
        .font(Theme.font(Theme.isPhone ? 32 : 22, .heavy))
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Capsule().fill(Theme.purple).shadow(color: .black.opacity(0.15), radius: 4, y: 2))
        .help("The cat levels up every time the star jar is full")
    }

    private func bannerText(_ item: RewardItem) -> String {
        let icon: String
        switch item.look {
        case .emoji(let e): icon = e
        default: icon = "🎁"
        }
        switch item.kind {
        case .treat: return "\(icon) Yummy \(item.name.lowercased())!"
        case .toy: return "\(icon) New toy: \(item.name)!"
        case .furniture: return "\(icon) New \(item.name.lowercased())!"
        }
    }
}
