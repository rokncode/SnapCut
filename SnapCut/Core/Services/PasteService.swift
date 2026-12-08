import AppKit
import CoreGraphics

/// Remembers which app was frontmost before SnapCut's panel appeared, hands
/// focus back to it after a selection, and (optionally) synthesises ⌘V so the
/// copied snippet lands directly in that app.
///
/// Posting key events requires the "Accessibility" grant. In a sandboxed app
/// this is requested through `CGRequestPostEventAccess()` — the hotkey itself
/// still uses Carbon and needs no permission (see CLAUDE.md decision #2).
@MainActor
final class PasteService {
    static let shared = PasteService()

    static let autoPasteKey = "SnapCutAutoPaste"

    private var previousApp: NSRunningApplication?
    private var didRequestAccessThisLaunch = false

    private init() {
        UserDefaults.standard.register(defaults: [Self.autoPasteKey: true])
    }

    var isAutoPasteEnabled: Bool {
        UserDefaults.standard.bool(forKey: Self.autoPasteKey)
    }

    var hasPostEventAccess: Bool { CGPreflightPostEventAccess() }

    /// Call right before SnapCut activates itself.
    func rememberFrontmostApp() {
        let front = NSWorkspace.shared.frontmostApplication
        if let front, front.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApp = front
        }
    }

    /// Give focus back to the app the user was in.
    func restorePreviousApp() {
        guard let app = previousApp, !app.isTerminated else {
            NSApp.hide(nil)
            return
        }
        NSApp.yieldActivation(to: app)
        if !app.activate() {
            NSApp.hide(nil)
        }
    }

    /// Restore the previous app and, if enabled and permitted, paste into it.
    func returnAndPaste() {
        restorePreviousApp()
        guard isAutoPasteEnabled else { return }
        guard hasPostEventAccess else {
            requestAccessOnce()
            return
        }
        let target = previousApp
        Task { @MainActor in
            // Wait (max ~0.5s) for the target to actually become frontmost,
            // otherwise ⌘V would be delivered to SnapCut's own panel.
            for _ in 0..<25 {
                if let target, NSWorkspace.shared.frontmostApplication?.processIdentifier == target.processIdentifier {
                    break
                }
                try? await Task.sleep(for: .milliseconds(20))
            }
            // When triggered from the hotkey the user is still holding ⌥ —
            // wait for modifiers to be released so the target sees a clean ⌘V.
            for _ in 0..<50 {
                let flags = CGEventSource.flagsState(.combinedSessionState)
                if flags.isDisjoint(with: [.maskAlternate, .maskShift, .maskControl, .maskCommand]) { break }
                try? await Task.sleep(for: .milliseconds(20))
            }
            try? await Task.sleep(for: .milliseconds(60))
            Self.postCommandV()
        }
    }

    func requestAccess() {
        _ = CGRequestPostEventAccess()
    }

    private func requestAccessOnce() {
        guard !didRequestAccessThisLaunch else { return }
        didRequestAccessThisLaunch = true
        requestAccess()
    }

    private static func postCommandV() {
        let vKey: CGKeyCode = 0x09 // kVK_ANSI_V
        let source = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
