import AVFoundation
import SwiftUI

/// The Settings window (Kitty Spelling ▸ Settings…, or ⌘,).
struct SettingsView: View {
    var body: some View {
        TabView {
            VoiceSettings()
                .tabItem { Label("Voice", systemImage: "speaker.wave.2.fill") }
            SoundSettings()
                .tabItem { Label("Sounds & Cat", systemImage: "pawprint.fill") }
            WordListSettings()
                .tabItem { Label("Words", systemImage: "list.bullet") }
        }
        #if os(macOS)
        .frame(width: 560, height: 480)
        #endif
    }
}

private struct VoiceSettings: View {
    @Environment(Speaker.self) private var speaker
    @AppStorage(Prefs.speechRate) private var rate = 0.85
    @AppStorage(Prefs.voiceID) private var voiceID = ""

    private let voices = Speaker.englishVoices

    var body: some View {
        Form {
            Picker("Voice", selection: $voiceID) {
                Text("Automatic (best English voice)").tag("")
                ForEach(voices, id: \.identifier) { v in
                    Text("\(v.name) (\(v.language)\(qualityLabel(v)))").tag(v.identifier)
                }
            }
            LabeledContent("Speed") {
                HStack {
                    Image(systemName: "tortoise.fill")
                    Slider(value: $rate, in: 0.5...1.1)
                    Image(systemName: "hare.fill")
                }
            }
            Button("Test: say “beautiful”") { speaker.say("beautiful") }
            Text("Nicer voices can be downloaded in System Settings ▸ Accessibility ▸ Spoken Content ▸ System Voice ▸ Manage Voices. Look for English voices marked Enhanced or Premium.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }

    private func qualityLabel(_ v: AVSpeechSynthesisVoice) -> String {
        switch v.quality {
        case .premium: return ", Premium"
        case .enhanced: return ", Enhanced"
        default: return ""
        }
    }
}

private struct SoundSettings: View {
    @AppStorage(Prefs.soundEffects) private var soundEffects = true
    @AppStorage(Prefs.catMeow) private var catMeow = true
    @AppStorage(Prefs.reviewWordCount) private var reviewCount = 2

    var body: some View {
        Form {
            Section("Sounds") {
                Toggle("Sound effects (right, wrong, cat noises)", isOn: $soundEffects)
                Toggle("Cat says “Meow!” when it gets a reward", isOn: $catMeow)
            }
            Section("Lessons") {
                Stepper("Review words at the end of a lesson: \(reviewCount)", value: $reviewCount, in: 0...5)
                Text("Review words are picked from earlier lessons, tricky words first.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

private struct WordListSettings: View {
    @Environment(AppStore.self) private var store
    @State private var search = ""

    private var words: [WordRecord] {
        let all = store.data.words.sorted { $0.text.localizedCaseInsensitiveCompare($1.text) == .orderedAscending }
        guard !search.isEmpty else { return all }
        return all.filter { $0.text.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(store.data.words.count) words saved · \(store.data.totalCorrect) spelled right · \(store.data.lessonsCompleted) lessons")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                TextField("Search", text: $search)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 150)
            }
            #if os(macOS)
            Table(words) {
                TableColumn("Word", value: \.text)
                TableColumn("Asked") { Text("\($0.timesAsked)") }.width(50)
                TableColumn("Right") { Text("\($0.timesCorrect)") }.width(50)
                TableColumn("Missed") { record in
                    Text("\(record.timesMissed)")
                        .foregroundStyle(record.timesMissed > 0 ? Color.red : Color.primary)
                }.width(55)
                TableColumn("") { record in
                    Button {
                        store.deleteWord(record.text)
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .help("Remove this word from the saved list")
                }.width(30)
            }
            #else
            List {
                ForEach(words) { record in
                    HStack {
                        Text(record.text).font(.headline)
                        Spacer()
                        Text("asked \(record.timesAsked) · right \(record.timesCorrect) · ")
                            .foregroundStyle(.secondary)
                        + Text("missed \(record.timesMissed)")
                            .foregroundStyle(record.timesMissed > 0 ? Color.red : Color.secondary)
                    }
                    .font(.callout)
                }
                .onDelete { offsets in
                    for i in offsets { store.deleteWord(words[i].text) }
                }
            }
            .listStyle(.plain)
            #endif
        }
        .padding()
    }
}
