import SwiftUI

struct SettingsView: View {
    @Bindable var locale: LocaleSettings
    @Bindable var hotkey: HotkeyPreference
    @AppStorage(PasteService.autoPasteKey) private var autoPaste = true
    @State private var hasPasteAccess = PasteService.shared.hasPostEventAccess

    var body: some View {
        Form {
            Section("Shortcut") {
                HotkeyRecorderView(preference: hotkey)
                Text("This combination opens SnapCut from anywhere. Click and press a new shortcut to change it.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Section("Paste") {
                Toggle("Paste automatically into the previous app", isOn: $autoPaste)
                if autoPaste && !hasPasteAccess {
                    HStack {
                        Text("SnapCut needs Accessibility permission to paste.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Grant Access") {
                            PasteService.shared.requestAccess()
                            hasPasteAccess = PasteService.shared.hasPostEventAccess
                        }
                    }
                }
            }
            Section("Language") {
                Picker(selection: $locale.current) {
                    ForEach(LocaleSettings.Language.allCases) { lang in
                        Text(verbatim: lang.nativeLabel).tag(lang)
                    }
                } label: {
                    Text("Language")
                }
                .pickerStyle(.inline)
                .labelsHidden()

                Text("Restart the app to fully apply the new language for some menus.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 500)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            hasPasteAccess = PasteService.shared.hasPostEventAccess
        }
        .navigationTitle("Settings")
    }
}
