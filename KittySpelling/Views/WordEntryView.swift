import SwiftUI

/// Screen 1: type the lesson's words, one at a time.
struct WordEntryView: View {
    @Binding var words: [String]
    var lastLessonWords: [String]
    var onStart: () -> Void

    @State private var typed = ""
    @State private var focusToken = 0
    @State private var message: String?
    @State private var suggestions: [String] = []

    var body: some View {
        Card {
            VStack(spacing: Theme.s(24)) {
                if Theme.isPhone {
                    // Keep the typing box at the top, above the iPhone keyboard.
                    Text("Type a word, then tap Done")
                        .font(Theme.font(30, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                } else {
                    Text("New lesson")
                        .font(Theme.font(52, .heavy))
                        .foregroundStyle(Theme.ink)
                    Text("Type a word and press Enter ⏎")
                        .font(Theme.font(26, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                }

                SpellingField(text: $typed, fontSize: Theme.s(48), focusToken: focusToken, onSubmit: addWord)
                    .frame(height: Theme.s(84))
                    .background(
                        RoundedRectangle(cornerRadius: Theme.s(22), style: .continuous)
                            .fill(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: Theme.s(22), style: .continuous)
                                .stroke(Theme.purple.opacity(0.5), lineWidth: 4)))
                    .frame(maxWidth: Theme.s(620))

                if let message {
                    Text(message)
                        .font(Theme.font(24, .bold))
                        .foregroundStyle(Theme.red)
                        .multilineTextAlignment(.center)
                }

                if !suggestions.isEmpty {
                    HStack(spacing: Theme.s(12)) {
                        Text("Did you mean")
                            .font(Theme.font(22, .semibold))
                            .foregroundStyle(Theme.ink.opacity(0.6))
                        ForEach(suggestions, id: \.self) { guess in
                            Button(guess) { add(guess) }
                                .buttonStyle(.plain)
                                .font(Theme.font(26, .bold))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(Capsule().fill(Theme.green.opacity(0.25)))
                        }
                    }
                }

                wordChips

                if !words.isEmpty {
                    Text(countText)
                        .font(Theme.font(24, .semibold))
                        .foregroundStyle(Theme.ink.opacity(0.6))
                }

                HStack(spacing: Theme.s(20)) {
                    if words.isEmpty && !lastLessonWords.isEmpty {
                        Button("Use last lesson's words") {
                            words = lastLessonWords
                            focusToken += 1
                        }
                        .buttonStyle(BigButtonStyle(color: Theme.pink))
                    }
                    Button("Start! ▶︎", action: onStart)
                        .buttonStyle(BigButtonStyle(color: words.isEmpty ? .gray : Theme.green))
                        .disabled(words.isEmpty)
                        .keyboardShortcut(.return, modifiers: .command)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var countText: String {
        words.count == 1 ? "1 word" : "\(words.count) words"
    }

    private var wordChips: some View {
        FlowLayout(spacing: 12) {
            ForEach(words, id: \.self) { word in
                HStack(spacing: Theme.s(8)) {
                    Text(word)
                        .font(Theme.font(28, .bold))
                    Button {
                        words.removeAll { $0 == word }
                        focusToken += 1
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: Theme.s(22)))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(Theme.ink.opacity(0.4))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(Theme.gold.opacity(0.35)))
                .foregroundStyle(Theme.ink)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: words)
        .frame(maxWidth: Theme.s(760))
    }

    private func addWord() {
        let word = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !word.isEmpty else {
            if !words.isEmpty { onStart() }   // Enter on an empty box starts the lesson
            return
        }
        let allowed = CharacterSet.letters.union(CharacterSet(charactersIn: " '-’"))
        guard word.unicodeScalars.allSatisfy(allowed.contains) else {
            message = "Only letters, please"
            return
        }
        guard EnglishDictionary.isCorrect(word) else {
            message = "Hmm, “\(word)” isn't spelled right. Please fix it."
            suggestions = EnglishDictionary.suggestions(for: word)
            Sounds.wrong()
            return
        }
        add(word)
    }

    private func add(_ word: String) {
        suggestions = []
        if words.contains(where: { WordRecord.key(for: $0) == WordRecord.key(for: word) }) {
            message = "“\(word)” is already in the list"
            typed = ""
            return
        }
        message = nil
        words.append(word)
        typed = ""
        focusToken += 1
        Sounds.pop()
    }
}

/// Lays children out in rows, wrapping like words in a paragraph.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.last.map { $0.y + $0.height } ?? 0
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(width: bounds.width, subviews: subviews)
        for row in rows {
            var x = bounds.minX + (bounds.width - row.width) / 2   // centre each row
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y),
                                      proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
        var y: CGFloat = 0
    }

    private func arrange(width maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        var y: CGFloat = 0
        for (i, sub) in subviews.enumerated() {
            let size = sub.sizeThatFits(.unspecified)
            let needed = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            if needed > maxWidth, !row.indices.isEmpty {
                row.y = y
                rows.append(row)
                y += row.height + spacing
                row = Row()
            }
            row.width = row.indices.isEmpty ? size.width : row.width + spacing + size.width
            row.height = max(row.height, size.height)
            row.indices.append(i)
        }
        if !row.indices.isEmpty {
            row.y = y
            rows.append(row)
        }
        return rows
    }
}
