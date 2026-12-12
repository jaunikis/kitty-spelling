import SwiftUI

struct ContentView: View {
    @Environment(AppStore.self) private var store

    private enum Phase {
        case entry
        case quiz(QuizEngine)
        case done(QuizEngine)
    }

    @State private var phase: Phase = .entry
    @State private var lessonWords: [String] = []
    @State private var lessonID = 0
    @State private var reward: RewardEvent?

    var body: some View {
        HStack(spacing: 24) {
            Group {
                switch phase {
                case .entry:
                    WordEntryView(words: $lessonWords,
                                  lastLessonWords: store.data.lastLessonWords,
                                  onStart: startLesson)
                case .quiz(let engine):
                    QuizView(engine: engine,
                             onCorrect: { _ in
                                 let filledJar = store.data.totalCorrect % AppStore.jarSize == 0
                                 reward = RewardEvent(item: store.grantReward(),
                                                      levelUp: filledJar ? store.catLevel : nil)
                             },
                             onFinish: { finished in
                                 store.finishLesson()
                                 withAnimation { phase = .done(finished) }
                             })
                    .id(lessonID)
                case .done(let engine):
                    LessonDoneView(engine: engine,
                                   onNewLesson: {
                                       lessonWords = []
                                       withAnimation { phase = .entry }
                                   },
                                   onSameWords: startLesson)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .topLeading) {
                // Settings, reachable from every screen.
                SettingsLink {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 24))
                        .padding(18)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.ink.opacity(0.35))
                .help("Settings (⌘,)")
            }

            sidePanel
        }
        .padding(28)
        .frame(minWidth: 1180, minHeight: 760)
        .background(Theme.background.ignoresSafeArea())
    }

    private var sidePanel: some View {
        CatPanelView(reward: reward,
                     totalCorrect: store.data.totalCorrect,
                     ownedItemIDs: store.data.ownedItems,
                     level: store.catLevel)
            .frame(width: 420)
            .shadow(color: .black.opacity(0.08), radius: 18, y: 8)
    }

    private func startLesson() {
        guard !lessonWords.isEmpty else { return }
        store.addToHistory(lessonWords)
        let reviewCount = Prefs.defaults.integer(forKey: Prefs.reviewWordCount)
        let review = store.pickReviewWords(count: reviewCount, excluding: lessonWords)
        lessonID += 1
        withAnimation { phase = .quiz(QuizEngine(lessonWords: lessonWords, reviewWords: review)) }
    }
}
