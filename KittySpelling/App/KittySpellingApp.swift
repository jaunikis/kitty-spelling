import SwiftUI

@main
struct KittySpellingApp: App {
    @State private var store = AppStore()
    @State private var speaker = Speaker()

    init() {
        Prefs.register()
    }

    var body: some Scene {
        WindowGroup("Kitty Spelling") {
            ContentView()
                .environment(store)
                .environment(speaker)
        }
        .defaultSize(width: 1380, height: 860)
        .windowResizability(.contentMinSize)

        Settings {
            SettingsView()
                .environment(store)
                .environment(speaker)
        }
    }
}
