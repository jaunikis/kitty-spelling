import Foundation
import Observation

/// Loads and saves `SaveData` to
/// ~/Library/Application Support/KittySpelling/progress.json
@Observable
final class AppStore {
    private(set) var data: SaveData

    /// Correct words needed to fill the star jar (and level up the cat).
    static let jarSize = 50

    /// The cat's level: 1 at the start, +1 for every full jar.
    var catLevel: Int { data.totalCorrect / Self.jarSize + 1 }
    @ObservationIgnored private let fileURL: URL

    static var defaultFileURL: URL {
        #if DEBUG
        if Demo.isOn {
            return FileManager.default.temporaryDirectory.appendingPathComponent("kitty-demo.json")
        }
        #endif
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("KittySpelling", isDirectory: true)
            .appendingPathComponent("progress.json")
    }

    init(fileURL: URL = AppStore.defaultFileURL) {
        self.fileURL = fileURL
        if !Demo.isOn, let raw = try? Data(contentsOf: fileURL) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            if let loaded = try? decoder.decode(SaveData.self, from: raw) {
                data = loaded
                return
            }
            // Keep a copy of an unreadable file rather than overwrite it.
            let backup = fileURL.deletingPathExtension().appendingPathExtension("unreadable.json")
            try? FileManager.default.copyItem(at: fileURL, to: backup)
        }
        data = SaveData()
        #if DEBUG
        if Demo.isOn { data = Demo.sampleData() }
        #endif
    }

    func save() {
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            try encoder.encode(data).write(to: fileURL, options: .atomic)
        } catch {
            NSLog("KittySpelling: could not save progress: \(error)")
        }
    }

    // MARK: - Words

    /// Makes sure every word of a new lesson is in the history.
    func addToHistory(_ words: [String]) {
        for word in words where index(of: word) == nil {
            data.words.append(WordRecord(text: word))
        }
        data.lastLessonWords = words
        save()
    }

    /// Picks review words from earlier lessons: one tricky word (spelled
    /// wrong before; more misses = more likely), the rest picked at random
    /// from all earlier words. With no tricky words, all are random.
    func pickReviewWords(count: Int, excluding current: [String]) -> [String] {
        guard count > 0 else { return [] }
        let excluded = Set(current.map(WordRecord.key(for:)))
        let candidates = data.words.filter { !excluded.contains($0.id) }
        let tricky = candidates.filter { $0.timesMissed > 0 }

        var picked = weightedPick(from: tricky, count: 1) { record in
            // Words spelled right many times since are less tricky now.
            let recovered = max(0, record.timesCorrect - record.timesMissed)
            return Double(record.timesMissed) * 3 / Double(1 + recovered)
        }
        let rest = candidates.filter { !picked.contains($0.text) }.shuffled()
        picked += rest.prefix(count - picked.count).map(\.text)
        return picked
    }

    private func weightedPick(from records: [WordRecord], count: Int,
                              weight: (WordRecord) -> Double) -> [String] {
        var pool = records.map { ($0.text, max(0.01, weight($0))) }
        var picked: [String] = []
        while picked.count < count, !pool.isEmpty {
            let total = pool.reduce(0) { $0 + $1.1 }
            var roll = Double.random(in: 0..<total)
            var chosen = pool.count - 1
            for (i, item) in pool.enumerated() {
                roll -= item.1
                if roll < 0 { chosen = i; break }
            }
            picked.append(pool[chosen].0)
            pool.remove(at: chosen)
        }
        return picked
    }

    /// Records one answer. Returns nothing; the total counter only grows.
    func record(word: String, correct: Bool) {
        if let i = index(of: word) {
            data.words[i].timesAsked += 1
            data.words[i].lastPracticed = Date()
            if correct { data.words[i].timesCorrect += 1 } else { data.words[i].timesMissed += 1 }
        }
        if correct {
            data.totalCorrect += 1
            if data.totalCorrect % Self.jarSize == 0 {
                // Jar full: the cat levels up and starts with an empty room.
                data.ownedItems = []
            }
        }
        save()
    }

    // MARK: - Cat rewards

    /// Chooses and saves the reward for one correct word.
    func grantReward() -> RewardItem {
        let item = RewardItem.pick(owned: Set(data.ownedItems))
        if item.kind == .treat {
            data.treatsEaten += 1
        } else if !data.ownedItems.contains(item.id) {
            data.ownedItems.append(item.id)
        }
        save()
        return item
    }

    func finishLesson() {
        data.lessonsCompleted += 1
        save()
    }

    // MARK: - Back up / restore

    /// Everything (words, star jar, cat) as a JSON file.
    func exportData() -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return (try? encoder.encode(data)) ?? Data()
    }

    /// Replaces all progress with a backup file. Throws if the file isn't a Kitty Spelling backup.
    func importData(_ raw: Data) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        data = try decoder.decode(SaveData.self, from: raw)
        save()
        NotificationCenter.default.post(name: .kittyProgressRestored, object: nil)
    }

    func deleteWord(_ word: String) {
        let key = WordRecord.key(for: word)
        data.words.removeAll { $0.id == key }
        save()
    }

    private func index(of word: String) -> Int? {
        let key = WordRecord.key(for: word)
        return data.words.firstIndex { $0.id == key }
    }
}

extension Notification.Name {
    /// Posted after a backup was restored, so the cat room can rebuild itself.
    static let kittyProgressRestored = Notification.Name("kittyProgressRestored")
}
