import SwiftUI

@main
struct KittySpellingApp: App {
    @State private var store = AppStore()
    @State private var speaker = Speaker()

    init() {
        Prefs.register()
        #if os(iOS)
        Sounds.setUpAudioSession()
        #endif
    }

    var body: some Scene {
        WindowGroup("Kitty Spelling") {
            ContentView()
                .environment(store)
                .environment(speaker)
        }
        #if os(macOS)
        .defaultSize(width: 1380, height: 860)
        .windowResizability(.contentMinSize)
        #endif

        #if os(macOS)
        Settings {
            SettingsView()
                .environment(store)
                .environment(speaker)
        }
        #endif
    }
}
