import Foundation

/// The rules of one lesson:
/// - the lesson words come in random order, the review words quietly at the end;
/// - a word spelled right is done and is not asked again;
/// - a word spelled wrong goes to the back of the line until it is spelled right.
struct QuizEngine {
    enum Outcome: Equatable {
        case correct(word: String)
        case wrong(word: String, typed: String)
    }

    private(set) var queue: [String]
    private(set) var totalWords: Int
    private(set) var doneCount = 0
    private(set) var missedWords: [String] = []
    private(set) var firstTryWords: [String] = []

    init(lessonWords: [String], reviewWords: [String]) {
        queue = lessonWords.shuffled() + reviewWords.shuffled()
        totalWords = queue.count
    }

    var current: String? { queue.first }
    var isFinished: Bool { queue.isEmpty }
    var remaining: Int { queue.count }

    static func normalize(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "\u{2018}", with: "'")
            .lowercased()
    }

    mutating func submit(_ typed: String) -> Outcome? {
        guard let word = queue.first else { return nil }
        queue.removeFirst()
        if Self.normalize(typed) == Self.normalize(word) {
            doneCount += 1
            if !missedWords.contains(word) { firstTryWords.append(word) }
            return .correct(word: word)
        } else {
            if !missedWords.contains(word) { missedWords.append(word) }
            queue.append(word)
            return .wrong(word: word, typed: typed)
        }
    }
}
