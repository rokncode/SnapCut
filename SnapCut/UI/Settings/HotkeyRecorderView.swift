import SwiftUI
import AppKit
import Carbon.HIToolbox

struct HotkeyRecorderView: View {
    @Bindable var preference: HotkeyPreference

    @State private var recording: Bool = false
    @State private var monitor: Any?

    var body: some View {
        Button {
            if recording { stop() } else { start() }
        } label: {
            HStack {
                Image(systemName: recording ? "record.circle.fill" : "keyboard")
                    .foregroundStyle(recording ? .red : .secondary)
                Text(recording ? "Press a key combination…" : preference.binding.display)
                    .font(recording ? .body : .body.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !recording {
                    Button("Reset") {
                        preference.binding = .default
                        HotkeyService.shared.apply(.default)
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(.secondary)
                    .font(.caption)
                }
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .onDisappear { stop() }
    }

    private func start() {
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            if event.type == .keyDown, let binding = HotkeyBinding(event: event) {
                preference.binding = binding
                HotkeyService.shared.apply(binding)
                stop()
                return nil
            }
            if event.keyCode == UInt16(kVK_Escape) {
                stop()
                return nil
            }
            return nil
        }
    }

    private func stop() {
        if let m = monitor { NSEvent.removeMonitor(m) }
        monitor = nil
        recording = false
    }
}
