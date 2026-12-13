import Foundation

/// Screenshot helper. Start the app with the launch argument `-demoData`
/// (and optionally `-demoScreen entry|quiz|done`) to show sample words, a
/// furnished cat room and a part-full star jar, without touching real progress.
/// Real players never see this: it is ignored unless those arguments are given.
enum Demo {
    static let isOn = CommandLine.arguments.contains("-demoData")

    static var screen: String? {
        guard let i = CommandLine.arguments.firstIndex(of: "-demoScreen"),
              i + 1 < CommandLine.arguments.count else { return nil }
        return CommandLine.arguments[i + 1]
    }

    static let lessonWords = ["because", "friend", "beautiful", "library", "February", "necessary"]

    static func sampleData() -> SaveData {
        var data = SaveData()
        let old = ["island", "rhythm", "separate", "Wednesday", "believe", "tomorrow"]
        for (i, w) in (lessonWords + old).enumerated() {
            var r = WordRecord(text: w)
            r.timesAsked = 3 + i % 3
            r.timesMissed = i % 4 == 0 ? 1 : 0
            r.timesCorrect = r.timesAsked - r.timesMissed
            r.lastPracticed = Date().addingTimeInterval(-Double(i) * 86_400)
            data.words.append(r)
        }
        data.totalCorrect = 87          // level 2, jar about 3/4 full
        data.lessonsCompleted = 9
        data.treatsEaten = 41
        data.ownedItems = ["house", "yarn", "scratchpost", "mouse", "cushion", "ball", "teddy", "plant"]
        data.lastLessonWords = lessonWords
        return data
    }
}
