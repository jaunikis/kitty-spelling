import SwiftUI

/// Screen 3: the end of a lesson.
struct LessonDoneView: View {
    var engine: QuizEngine
    var onNewLesson: () -> Void
    var onSameWords: () -> Void

    @State private var appeared = false

    var body: some View {
        Card {
            VStack(spacing: Theme.s(26)) {
                Text("🎉")
                    .font(.system(size: Theme.s(90)))
                    .scaleEffect(appeared ? 1 : 0.2)
                    .rotationEffect(.degrees(appeared ? 0 : -40))
                Text("Lesson complete!")
                    .font(Theme.font(56, .heavy))
                    .foregroundStyle(Theme.ink)

                HStack(spacing: Theme.s(30)) {
                    stat(number: engine.totalWords, label: "words", color: Theme.purple)
                    stat(number: engine.firstTryWords.count, label: "right first time", color: Theme.green)
                    stat(number: engine.missedWords.count, label: "to practise", color: Theme.pink)
                }

                if !engine.missedWords.isEmpty {
                    VStack(spacing: Theme.s(8)) {
                        Text("Tricky words:")
                            .font(Theme.font(24, .semibold))
                            .foregroundStyle(Theme.ink.opacity(0.6))
                        Text(engine.missedWords.joined(separator: "   •   "))
                            .font(Theme.font(32, .bold))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                    }
                }

                HStack(spacing: Theme.s(20)) {
                    Button("Same words again", action: onSameWords)
                        .buttonStyle(BigButtonStyle(color: Theme.pink))
                    Button("New lesson ▶︎", action: onNewLesson)
                        .buttonStyle(BigButtonStyle(color: Theme.green))
                        .keyboardShortcut(.defaultAction)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            Sounds.lessonDone()
            withAnimation(.spring(response: 0.6, dampingFraction: 0.5)) { appeared = true }
        }
    }

    private func stat(number: Int, label: String, color: Color) -> some View {
        VStack(spacing: Theme.s(4)) {
            Text("\(number)")
                .font(Theme.font(64, .heavy))
                .foregroundStyle(color)
            Text(label)
                .font(Theme.font(20, .semibold))
                .foregroundStyle(Theme.ink.opacity(0.6))
        }
        .frame(minWidth: Theme.s(150))
    }
}
