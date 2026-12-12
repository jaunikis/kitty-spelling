#if os(macOS)
import AppKit
#else
import UIKit
#endif

/// Checks words against the built-in English dictionary, so a word
/// typed wrongly never gets into a lesson.
enum EnglishDictionary {
    private static let wanted = ["en_US", "en_GB", "en_AU", "en_CA", "en"]

    #if os(macOS)
    private static var languages: [String] {
        let available = NSSpellChecker.shared.availableLanguages
        let list = wanted.filter(available.contains)
        return list.isEmpty ? ["en"] : list
    }

    static func isCorrect(_ word: String) -> Bool {
        let checker = NSSpellChecker.shared
        for language in languages {
            let range = checker.checkSpelling(of: word, startingAt: 0, language: language,
                                              wrap: false, inSpellDocumentWithTag: 0, wordCount: nil)
            if range.location == NSNotFound { return true }
        }
        return false
    }

    static func suggestions(for word: String, limit: Int = 4) -> [String] {
        let checker = NSSpellChecker.shared
        let range = NSRange(location: 0, length: (word as NSString).length)
        var result: [String] = []
        for language in languages {
            for guess in checker.guesses(forWordRange: range, in: word, language: language,
                                         inSpellDocumentWithTag: 0) ?? [] where !result.contains(guess) {
                result.append(guess)
            }
        }
        return Array(result.prefix(limit))
    }
    #else
    private static var languages: [String] {
        let available = UITextChecker.availableLanguages
        let list = wanted.filter(available.contains)
        return list.isEmpty ? ["en_US"] : list
    }

    static func isCorrect(_ word: String) -> Bool {
        let checker = UITextChecker()
        let range = NSRange(location: 0, length: (word as NSString).length)
        for language in languages {
            let bad = checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0,
                                                    wrap: false, language: language)
            if bad.location == NSNotFound { return true }
        }
        return false
    }

    static func suggestions(for word: String, limit: Int = 4) -> [String] {
        let checker = UITextChecker()
        let range = NSRange(location: 0, length: (word as NSString).length)
        var result: [String] = []
        for language in languages {
            for guess in checker.guesses(forWordRange: range, in: word, language: language) ?? []
            where !result.contains(guess) {
                result.append(guess)
            }
        }
        return Array(result.prefix(limit))
    }
    #endif
}
