import SwiftUI

@main
struct ThumbArcApp: App {
    @StateObject private var settingsStore = KeyboardSettingsStore()

    var body: some Scene {
        WindowGroup {
            ContentView(settings: settingsStore)
        }
    }
}
