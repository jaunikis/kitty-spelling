import Foundation

/// What the cat does with an item.
enum CatAction: String, Codable {
    case eat        // treats: munch, then it's gone
    case bat        // swat it with a paw, it wobbles
    case chase      // it scoots away, the cat pounces after it
    case cuddle     // hugs it and dozes
    case sleep      // curls up on/in it
    case scratch    // scratches it with both paws
    case sniff      // sniffs it, happy
}

enum RewardKind: String, Codable {
    case treat, toy, furniture
}

/// How an item is drawn: an emoji, or one of the hand-drawn pieces.
enum ItemLook: Hashable {
    case emoji(String)
    case catHouse, scratchPost, scratchPad, cushion, catTree
}

struct RewardItem: Identifiable, Hashable {
    let id: String
    let name: String
    let kind: RewardKind
    let action: CatAction
    let look: ItemLook

    static let treats: [RewardItem] = [
        .init(id: "fish", name: "Fish", kind: .treat, action: .eat, look: .emoji("🐟")),
        .init(id: "shrimp", name: "Shrimp", kind: .treat, action: .eat, look: .emoji("🍤")),
        .init(id: "milk", name: "Milk", kind: .treat, action: .eat, look: .emoji("🥛")),
        .init(id: "cookie", name: "Cookie", kind: .treat, action: .eat, look: .emoji("🍪")),
        .init(id: "chicken", name: "Chicken", kind: .treat, action: .eat, look: .emoji("🍗")),
        .init(id: "cheese", name: "Cheese", kind: .treat, action: .eat, look: .emoji("🧀")),
        .init(id: "sushi", name: "Sushi", kind: .treat, action: .eat, look: .emoji("🍣")),
        .init(id: "cupcake", name: "Cupcake", kind: .treat, action: .eat, look: .emoji("🧁")),
    ]

    static let toys: [RewardItem] = [
        .init(id: "yarn", name: "Yarn ball", kind: .toy, action: .bat, look: .emoji("🧶")),
        .init(id: "mouse", name: "Toy mouse", kind: .toy, action: .chase, look: .emoji("🐭")),
        .init(id: "feather", name: "Feather", kind: .toy, action: .bat, look: .emoji("🪶")),
        .init(id: "ball", name: "Ball", kind: .toy, action: .chase, look: .emoji("🎾")),
        .init(id: "butterfly", name: "Butterfly", kind: .toy, action: .chase, look: .emoji("🦋")),
        .init(id: "ribbon", name: "Ribbon", kind: .toy, action: .bat, look: .emoji("🎀")),
        .init(id: "balloon", name: "Balloon", kind: .toy, action: .bat, look: .emoji("🎈")),
        .init(id: "teddy", name: "Teddy", kind: .toy, action: .cuddle, look: .emoji("🧸")),
        .init(id: "yoyo", name: "Yo-yo", kind: .toy, action: .bat, look: .emoji("🪀")),
        .init(id: "toyfish", name: "Toy fish", kind: .toy, action: .chase, look: .emoji("🐠")),
    ]

    static let furniture: [RewardItem] = [
        .init(id: "house", name: "Cat house", kind: .furniture, action: .sleep, look: .catHouse),
        .init(id: "scratchpost", name: "Scratch post", kind: .furniture, action: .scratch, look: .scratchPost),
        .init(id: "scratchpad", name: "Scratch pad", kind: .furniture, action: .scratch, look: .scratchPad),
        .init(id: "cushion", name: "Cushion", kind: .furniture, action: .sleep, look: .cushion),
        .init(id: "cattree", name: "Cat tree", kind: .furniture, action: .scratch, look: .catTree),
        .init(id: "box", name: "Box", kind: .furniture, action: .sleep, look: .emoji("📦")),
        .init(id: "plant", name: "Cat grass", kind: .furniture, action: .sniff, look: .emoji("🪴")),
    ]

    static let all = treats + toys + furniture

    static func byID(_ id: String) -> RewardItem? { all.first { $0.id == id } }

    /// Picks the reward for one correct word. Mostly treats, often toys,
    /// sometimes furniture. New toys and furniture come before repeats.
    static func pick(owned: Set<String>) -> RewardItem {
        let newToys = toys.filter { !owned.contains($0.id) }
        let newFurniture = furniture.filter { !owned.contains($0.id) }
        let roll = Double.random(in: 0..<1)
        if roll < 0.12, let item = newFurniture.randomElement() { return item }
        if roll < 0.40 { return newToys.randomElement() ?? toys.randomElement()! }
        return treats.randomElement()!
    }
}
