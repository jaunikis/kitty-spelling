import SwiftUI

/// One reward handed to the cat. A new `id` each time, even for the same item.
struct RewardEvent: Equatable {
    let id = UUID()
    let item: RewardItem
}

/// The right-hand side of the window: the cat's room, with the star jar
/// on the wall and a little banner naming each new reward.
struct CatPanelView: View {
    var reward: RewardEvent?
    var totalCorrect: Int
    var ownedItemIDs: [String]

    @State private var room: CatRoom?
    @State private var banner: RewardEvent?

    var body: some View {
        ZStack(alignment: .top) {
            if let room {
                CatRoomView(room: room)
            }

            ProgressJarView(total: totalCorrect)
                .scaleEffect(0.72, anchor: .topTrailing)
                .padding(.top, 14)
                .padding(.trailing, 16)
                .frame(maxWidth: .infinity, alignment: .topTrailing)

            if let banner {
                Text("\(bannerText(banner.item))")
                    .font(Theme.font(24, .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Theme.purple).shadow(radius: 6, y: 3))
                    .padding(.top, 236)
                    .transition(.scale.combined(with: .opacity))
                    .id(banner.id)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
        .onAppear {
            if room == nil { room = CatRoom(ownedItemIDs: ownedItemIDs) }
        }
        .onChange(of: reward) { _, event in
            guard let event else { return }
            // A short pause after the "correct!" sound before the reward arrives.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                room?.give(event.item)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) { banner = event }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.9) {
                if banner?.id == event.id {
                    withAnimation(.easeOut(duration: 0.3)) { banner = nil }
                }
            }
        }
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
