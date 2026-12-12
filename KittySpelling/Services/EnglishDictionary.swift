import AppKit

/// Checks words against the Mac's built-in English dictionary, so a word
/// typed wrongly never gets into a lesson.
enum EnglishDictionary {
    private static var languages: [String] {
        let available = NSSpellChecker.shared.availableLanguages
        let wanted = ["en_US", "en_GB", "en_AU", "en_CA", "en"].filter(available.contains)
        return wanted.isEmpty ? ["en"] : wanted
    }

    /// True if the word is spelled correctly in US or UK English.
    static func isCorrect(_ word: String) -> Bool {
        let checker = NSSpellChecker.shared
        for language in languages {
            let range = checker.checkSpelling(of: word, startingAt: 0, language: language,
                                              wrap: false, inSpellDocumentWithTag: 0, wordCount: nil)
            if range.location == NSNotFound { return true }
        }
        return false
    }

    /// The dictionary's best guesses for a misspelled word.
    static func suggestions(for word: String, limit: Int = 4) -> [String] {
        let checker = NSSpellChecker.shared
        let range = NSRange(location: 0, length: (word as NSString).length)
        var result: [String] = []
        for language in languages {
            let guesses = checker.guesses(forWordRange: range, in: word, language: language,
                                          inSpellDocumentWithTag: 0) ?? []
            for guess in guesses where !result.contains(guess) {
                result.append(guess)
            }
        }
        return Array(result.prefix(limit))
    }
}
