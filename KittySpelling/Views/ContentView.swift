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
    @State private var happyTick = 0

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
                             onCorrect: { _ in happyTick += 1 },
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

            sidePanel
        }
        .padding(28)
        .frame(minWidth: 1100, minHeight: 760)
        .background(Theme.background.ignoresSafeArea())
    }

    private var sidePanel: some View {
        VStack(spacing: 24) {
            CatCornerView(happyTick: happyTick)
                .frame(maxHeight: .infinity)
            ProgressJarView(total: store.data.totalCorrect)
        }
        .padding(24)
        .frame(width: 280)
        .background(
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .fill(Color.white.opacity(0.6)))
    }

    private func startLesson() {
        guard !lessonWords.isEmpty else { return }
        store.addToHistory(lessonWords)
        let review = store.pickReviewWords(count: 2, excluding: lessonWords)
        lessonID += 1
        withAnimation { phase = .quiz(QuizEngine(lessonWords: lessonWords, reviewWords: review)) }
    }
}
