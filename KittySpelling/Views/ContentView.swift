import SwiftUI

struct ContentView: View {
    @Environment(AppStore.self) private var store
    @Environment(Speaker.self) private var speaker

    private enum Phase {
        case entry
        case quiz(QuizEngine)
        case done(QuizEngine)
    }

    @State private var phase: Phase = .entry
    @State private var lessonWords: [String] = []
    @State private var lessonID = 0
    @State private var reward: RewardEvent?

    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height * 1.15 && geo.size.width > 900
            let gap = Theme.s(24)
            Group {
                if wide {
                    // Mac, and iPad held sideways: game on the left, cat on the right.
                    HStack(spacing: gap) {
                        game
                        catPanel
                            .frame(width: min(420, geo.size.width * 0.36))
                    }
                } else {
                    // iPhone, and iPad held upright: cat room on top, game below.
                    VStack(spacing: Theme.s(16)) {
                        catPanel
                            .frame(height: max(Theme.isPhone ? 170 : 220, geo.size.height * (Theme.isPhone ? 0.40 : 0.38)))
                        game
                    }
                }
            }
            .padding(Theme.isPhone ? 10 : 28)
        }
        #if os(macOS)
        .frame(minWidth: 1180, minHeight: 760)
        #endif
        .background(Theme.background.ignoresSafeArea())
        .onAppear(perform: setUpDemo)
        #if os(iOS)
        .sheet(isPresented: $showSettings) {
            NavigationStack {
                SettingsView()
                    .environment(store)
                    .environment(speaker)
                    .navigationTitle("Settings")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showSettings = false }
                        }
                    }
            }
        }
        #endif
    }

    private var game: some View {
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Theme.isPhone ? .top : .center)
        .overlay(alignment: .topLeading) { settingsButton }
    }

    /// Settings, reachable from every screen.
    @ViewBuilder private var settingsButton: some View {
        let gear = Image(systemName: "gearshape.fill")
            .font(.system(size: Theme.s(24) + (Theme.isPhone ? 6 : 0)))
            .padding(Theme.isPhone ? 10 : 18)
            .contentShape(Rectangle())
        #if os(macOS)
        SettingsLink { gear }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.ink.opacity(0.35))
            .help("Settings (⌘,)")
        #else
        Button { showSettings = true } label: { gear }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.ink.opacity(0.35))
        #endif
    }

    private var catPanel: some View {
        CatPanelView(reward: reward,
                     totalCorrect: store.data.totalCorrect,
                     ownedItemIDs: store.data.ownedItems,
                     level: store.catLevel)
            .shadow(color: .black.opacity(0.08), radius: 18, y: 8)
    }

    /// Screenshot mode only (see `Demo`).
    private func setUpDemo() {
        guard Demo.isOn, let screen = Demo.screen else { return }
        lessonWords = Demo.lessonWords
        switch screen {
        case "quiz":
            startLesson()
        case "done":
            var engine = QuizEngine(lessonWords: Demo.lessonWords, reviewWords: ["rhythm", "island"])
            while let word = engine.current {
                _ = engine.submit(word == "necessary" && engine.missedWords.isEmpty ? "neccesary" : word)
            }
            phase = .done(engine)
        default:
            break
        }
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
