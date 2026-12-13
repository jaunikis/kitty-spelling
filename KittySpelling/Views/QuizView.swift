import SwiftUI

/// Screen 2: the app says a word, the child types it.
struct QuizView: View {
    @Environment(AppStore.self) private var store
    @Environment(Speaker.self) private var speaker

    @State var engine: QuizEngine
    var onCorrect: (String) -> Void = { _ in }
    var onFinish: (QuizEngine) -> Void

    private enum Feedback: Equatable {
        case none
        case correct(String)
        case wrong(word: String, typed: String)
    }

    @State private var typed = ""
    @State private var feedback: Feedback = .none
    @State private var focusToken = 0
    @State private var advanceTask: Task<Void, Never>?
    @State private var praise = "Great job!"

    private static let praises = ["Great job!", "Purr-fect!", "Super!", "Brilliant!",
                                  "You got it!", "Awesome!", "Meow-velous!", "Well done!"]

    var body: some View {
        Card {
            VStack(spacing: Theme.s(28)) {
                progressHeader
                if !Theme.isPhone { Spacer(minLength: 0) }
                switch feedback {
                case .none: askView
                case .correct(let word): correctView(word)
                case .wrong(let word, let typed): wrongView(word: word, typed: typed)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { sayCurrent() }
        .onDisappear {
            advanceTask?.cancel()
            speaker.stop()
        }
    }

    // MARK: - Pieces

    private var progressHeader: some View {
        VStack(spacing: Theme.s(10)) {
            Text("Word \(min(engine.doneCount + 1, engine.totalWords)) of \(engine.totalWords)")
                .font(Theme.font(28, .heavy))
                .foregroundStyle(Theme.ink.opacity(0.7))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.ink.opacity(0.08))
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.pink, Theme.purple],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(24, geo.size.width * fraction))
                        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: fraction)
                }
            }
            .frame(height: Theme.s(22))
            .frame(maxWidth: Theme.s(600))
        }
    }

    private var fraction: CGFloat {
        guard engine.totalWords > 0 else { return 0 }
        return CGFloat(engine.doneCount) / CGFloat(engine.totalWords)
    }

    private var askView: some View {
        VStack(spacing: Theme.s(32)) {
            if Theme.isPhone {
                // iPhone: the keyboard takes half the screen, so the typing box
                // goes right at the top with the buttons just below it.
                answerField
                HStack(spacing: 10) {
                    sayAgainButton
                    checkButton
                }
            } else {
                speakerButton
                sayAgainButton
                Text("Listen and type the word")
                    .font(Theme.font(28, .semibold))
                    .foregroundStyle(Theme.ink.opacity(0.6))
                answerField
                checkButton
            }
        }
    }

    private var speakerButton: some View {
        Button(action: sayCurrent) {
            ZStack {
                Circle()
                    .fill(Theme.purple.opacity(0.15))
                    .frame(width: Theme.s(150), height: Theme.s(150))
                    .scaleEffect(speaker.isSpeaking ? 1.15 : 1)
                    .animation(speaker.isSpeaking
                               ? .easeInOut(duration: 0.5).repeatForever(autoreverses: true)
                               : .default, value: speaker.isSpeaking)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: Theme.s(64), weight: .bold))
                    .foregroundStyle(Theme.purple)
            }
        }
        .buttonStyle(.plain)
        .help("Hear the word again")
    }

    private var sayAgainButton: some View {
        Button(action: sayCurrent) {
            Label("Say it again", systemImage: "arrow.counterclockwise")
        }
        .buttonStyle(BigButtonStyle(color: Theme.pink))
    }

    private var answerField: some View {
        SpellingField(text: $typed, fontSize: Theme.s(64), focusToken: focusToken, onSubmit: submit)
            .frame(height: Theme.s(104))
            .background(
                RoundedRectangle(cornerRadius: Theme.s(26), style: .continuous)
                    .fill(Color.white)
                    .overlay(RoundedRectangle(cornerRadius: Theme.s(26), style: .continuous)
                        .stroke(Theme.purple.opacity(0.5), lineWidth: 5)))
            .frame(maxWidth: Theme.s(640))
    }

    private var checkButton: some View {
        Button("Check ✓", action: submit)
            .buttonStyle(BigButtonStyle(color: typed.isEmpty ? .gray : Theme.green))
            .disabled(typed.isEmpty)
    }

    private func correctView(_ word: String) -> some View {
        VStack(spacing: Theme.s(18)) {
            Text(praise)
                .font(Theme.font(40, .heavy))
                .foregroundStyle(Theme.gold)
            Text(word)
                .font(Theme.font(110, .heavy))
                .foregroundStyle(Theme.green)
                .minimumScaleFactor(0.3)
                .lineLimit(1)
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: Theme.s(70)))
                .foregroundStyle(Theme.green)
        }
        .transition(.scale(scale: 0.5).combined(with: .opacity))
    }

    private func wrongView(word: String, typed: String) -> some View {
        VStack(spacing: Theme.s(18)) {
            Text("Oops! Not quite.")
                .font(Theme.font(40, .heavy))
                .foregroundStyle(Theme.red)
            Text(typed)
                .font(Theme.font(54, .bold))
                .strikethrough(true, color: Theme.red)
                .foregroundStyle(Theme.red.opacity(0.8))
                .lineLimit(1)
                .minimumScaleFactor(0.3)
            Text("It is spelled:")
                .font(Theme.font(28, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.6))
            Text(word)
                .font(Theme.font(100, .heavy))
                .foregroundStyle(Theme.green)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
            Text("We'll try this one again later 💪")
                .font(Theme.font(24, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.6))
            Button("OK ▶︎", action: advance)
                .buttonStyle(BigButtonStyle())
                .keyboardShortcut(.defaultAction)
        }
        .transition(.scale(scale: 0.8).combined(with: .opacity))
    }

    // MARK: - Actions

    private func sayCurrent() {
        guard feedback == .none, let word = engine.current else { return }
        speaker.say(word)
    }

    private func submit() {
        guard feedback == .none else { return }
        guard !typed.trimmingCharacters(in: .whitespaces).isEmpty else {
            sayCurrent()
            return
        }
        guard let outcome = engine.submit(typed) else { return }
        speaker.stop()
        switch outcome {
        case .correct(let word):
            store.record(word: word, correct: true)
            Sounds.correct()
            praise = Self.praises.randomElement()!
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { feedback = .correct(word) }
            onCorrect(word)
            scheduleAdvance(after: 1.8)
        case .wrong(let word, let typedWord):
            store.record(word: word, correct: false)
            Sounds.wrong()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                feedback = .wrong(word: word, typed: typedWord)
            }
            Task {
                try? await Task.sleep(for: .milliseconds(700))
                if case .wrong = feedback { speaker.say(word, slow: true) }
            }
            scheduleAdvance(after: 6)
        }
    }

    private func scheduleAdvance(after seconds: Double) {
        advanceTask?.cancel()
        advanceTask = Task {
            try? await Task.sleep(for: .seconds(seconds))
            if !Task.isCancelled { advance() }
        }
    }

    private func advance() {
        advanceTask?.cancel()
        advanceTask = nil
        guard feedback != .none else { return }
        typed = ""
        withAnimation(.easeInOut(duration: 0.25)) { feedback = .none }
        if engine.isFinished {
            onFinish(engine)
        } else {
            focusToken += 1
            // A short breather before the next word is read out.
            speaker.stop()
            advanceTask = Task {
                try? await Task.sleep(for: .milliseconds(500))
                if !Task.isCancelled { sayCurrent() }
            }
        }
    }
}
