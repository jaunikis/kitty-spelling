import Foundation

/// One word the child has ever practised.
struct WordRecord: Codable, Identifiable, Hashable {
    var id: String { WordRecord.key(for: text) }

    var text: String
    var timesAsked: Int = 0
    var timesCorrect: Int = 0
    var timesMissed: Int = 0
    var firstAdded: Date = Date()
    var lastPracticed: Date?

    init(text: String) {
        self.text = text
    }

    static func key(for word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    // Tolerant decoding so older save files keep working when fields are added.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        text = try c.decode(String.self, forKey: .text)
        timesAsked = try c.decodeIfPresent(Int.self, forKey: .timesAsked) ?? 0
        timesCorrect = try c.decodeIfPresent(Int.self, forKey: .timesCorrect) ?? 0
        timesMissed = try c.decodeIfPresent(Int.self, forKey: .timesMissed) ?? 0
        firstAdded = try c.decodeIfPresent(Date.self, forKey: .firstAdded) ?? Date()
        lastPracticed = try c.decodeIfPresent(Date.self, forKey: .lastPracticed)
    }
}

/// Everything the app remembers between lessons. Saved as one JSON file.
struct SaveData: Codable {
    var words: [WordRecord] = []
    /// Every correctly spelled word, ever. Never goes down.
    var totalCorrect: Int = 0
    var lessonsCompleted: Int = 0
    var lastLessonWords: [String] = []
    /// Toys and furniture the cat owns (ids from `RewardItem`), oldest first.
    var ownedItems: [String] = []
    var treatsEaten: Int = 0

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        words = try c.decodeIfPresent([WordRecord].self, forKey: .words) ?? []
        totalCorrect = try c.decodeIfPresent(Int.self, forKey: .totalCorrect) ?? 0
        lessonsCompleted = try c.decodeIfPresent(Int.self, forKey: .lessonsCompleted) ?? 0
        lastLessonWords = try c.decodeIfPresent([String].self, forKey: .lastLessonWords) ?? []
        ownedItems = try c.decodeIfPresent([String].self, forKey: .ownedItems) ?? []
        treatsEaten = try c.decodeIfPresent(Int.self, forKey: .treatsEaten) ?? 0
    }
}
