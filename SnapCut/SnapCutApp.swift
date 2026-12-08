import SwiftUI

@main
struct SnapCutApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var locale = LocaleSettings.shared
    @State private var hotkey = HotkeyPreference.shared

    var body: some Scene {
        MenuBarExtra("SnapCut", systemImage: "scissors") {
            Button("Search (\(hotkey.binding.display))") { appDelegate.toggleSearch() }
            Button("New Snippet") { appDelegate.showNewSnippet() }
            Button("Manage") { appDelegate.showManagement() }
            Divider()
            SettingsLink {
                Text("Settings")
            }
            Divider()
            Button("Quit") { NSApp.terminate(nil) }
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(locale: locale, hotkey: hotkey)
                .snapCutLocale(locale)
        }
    }
}
