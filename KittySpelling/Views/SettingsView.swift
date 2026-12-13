import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

/// The Settings window (Kitty Spelling ▸ Settings…, or ⌘,).
struct SettingsView: View {
    var body: some View {
        TabView {
            HowToPlay()
                .tabItem { Label("How to play", systemImage: "questionmark.circle.fill") }
            VoiceSettings()
                .tabItem { Label("Voice", systemImage: "speaker.wave.2.fill") }
            SoundSettings()
                .tabItem { Label("Sounds & Cat", systemImage: "pawprint.fill") }
            WordListSettings()
                .tabItem { Label("Words", systemImage: "list.bullet") }
            BackupSettings()
                .tabItem { Label("Backup", systemImage: "externaldrive.fill") }
        }
        #if os(macOS)
        .frame(width: 600, height: 560)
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

private struct HowToPlay: View {
    private struct Topic: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let text: String
    }

    private let topics: [Topic] = [
        .init(icon: "✏️", title: "1. Type the words",
              text: "Type the words you want to practise, one at a time, and press Enter (Return on iPad/iPhone) after each. Words that are spelled wrong are not accepted, and the app suggests the right spelling to tap. Tap the little ✕ to remove a word. \"Use last lesson's words\" brings back the previous list. When the list is ready, press Start (or press Enter on an empty box)."),
        .init(icon: "🔊", title: "2. Listen and spell",
              text: "The app reads one word at a time, in random order. Type it and press Enter or Check. Need to hear it again? Press the big speaker or \"Say it again\", or press Enter with the box empty. You can start typing straight away; the box is always ready."),
        .init(icon: "✅", title: "Right!",
              text: "A happy sound plays and the word is shown big and green. A word spelled right is done for this lesson."),
        .init(icon: "❌", title: "Not quite",
              text: "A different sound plays, and the correct spelling is shown and read out slowly. That word comes back at the end of the lesson until it is spelled right. Press OK to go on."),
        .init(icon: "🔁", title: "Review words",
              text: "At the end of each lesson a few earlier words are quietly added: one tricky word (spelled wrong before) and the rest picked at random. How many is set under Sounds & Cat."),
        .init(icon: "🐱", title: "Your cat",
              text: "Every right word gives the cat a present that drops into its room: a treat to eat, a toy to play with, or furniture like a cat house, scratch post or cushion. Toys and furniture stay in the room. When nothing is happening the cat wanders, naps, grooms and plays by itself."),
        .init(icon: "🫳", title: "Pet the cat",
              text: "Click or tap the cat to pet it. It leans into your hand, purrs and shows hearts."),
        .init(icon: "✋", title: "Move things around",
              text: "Drag the cat to pick it up and carry it anywhere in the room. Drag toys, treats and furniture too. Drop a toy or treat on the cat and it plays with it or eats it straight away."),
        .init(icon: "⭐️", title: "Star jar and cat levels",
              text: "Every right word adds a star to the jar on the wall, and the number counts every word you have ever spelled right. When the jar holds 50 stars it goes on the shelf, the cat levels up, gets a new coat colour, and the room is cleared for a fresh start. The badge shows your cat's level."),
        .init(icon: "🏁", title: "End of the lesson",
              text: "You see how many words were right first time and which ones were tricky. Practise the same words again or start a new lesson."),
        .init(icon: "⚙️", title: "Settings",
              text: "The gear opens Settings: choose the voice and how fast it speaks, turn sounds and the cat's meow on or off, set the number of review words, see every word ever practised (with how often it was right or missed), and save or restore a backup of all progress (to move it to another Mac, iPad or iPhone)."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("How to play Kitty Spelling")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                ForEach(topics) { topic in
                    HStack(alignment: .top, spacing: 12) {
                        Text(topic.icon).font(.system(size: 28))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(topic.title)
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                            Text(topic.text)
                                .font(.system(size: 15, design: .rounded))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// Save all progress to a file, or load it back (to move to another Mac,
/// iPad or iPhone, or to keep a safe copy).
private struct BackupSettings: View {
    @Environment(AppStore.self) private var store
    @State private var exporting = false
    @State private var importing = false
    @State private var pendingRestore: Data?
    @State private var message: String?

    var body: some View {
        Form {
            Section {
                Text("Save every word, the star jar and the cat (level, toys and furniture) to one file. Open that file on another Mac, iPad or iPhone to carry on there.")
                    .foregroundStyle(.secondary)
                Button {
                    exporting = true
                } label: {
                    Label("Save a backup…", systemImage: "square.and.arrow.up")
                }
                Button {
                    importing = true
                } label: {
                    Label("Restore from a backup…", systemImage: "square.and.arrow.down")
                }
            }
            if let message {
                Section { Text(message) }
            }
        }
        .formStyle(.grouped)
        .fileExporter(isPresented: $exporting,
                      document: ProgressDocument(data: store.exportData()),
                      contentType: .json,
                      defaultFilename: "KittySpelling-backup") { result in
            if case .failure(let error) = result { message = "Could not save: \(error.localizedDescription)" }
            else { message = "Backup saved." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    pendingRestore = data
                } else {
                    message = "Could not read that file."
                }
            case .failure(let error):
                message = "Could not open: \(error.localizedDescription)"
            }
        }
        .alert("Replace all progress?", isPresented: Binding(
            get: { pendingRestore != nil },
            set: { if !$0 { pendingRestore = nil } })
        ) {
            Button("Replace", role: .destructive) {
                if let data = pendingRestore {
                    do {
                        try store.importData(data)
                        message = "Progress restored: \(store.data.words.count) words, \(store.data.totalCorrect) stars, cat level \(store.catLevel)."
                    } catch {
                        message = "That file isn't a Kitty Spelling backup."
                    }
                }
                pendingRestore = nil
            }
            Button("Cancel", role: .cancel) { pendingRestore = nil }
        } message: {
            Text("The words, star jar and cat on this device will be replaced by the ones in the backup.")
        }
    }
}

struct ProgressDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
