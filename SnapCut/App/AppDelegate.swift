import AppKit
import SwiftUI
import CryptoKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var searchPanel: NSPanel?
    private var multiStepPanel: NSPanel?
    private var managementWindow: NSWindow?
    private var resignKeyObserver: NSObjectProtocol?
    private var multiStepResizeObserver: NSObjectProtocol?

    private(set) var vault: VaultManager!
    private let multiStepCoordinator = MultiStepCoordinator()
    private let localeSettings = LocaleSettings.shared
    private let hotkeyPreference = HotkeyPreference.shared

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        bootVault()
        installHotkey()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    // MARK: - Boot

    private func bootVault() {
        do {
            let key = try KeychainStore.ensureMasterKey()
            let url = try VaultManager.defaultURL()
            let v = VaultManager(key: key, fileURL: url)
            try v.load()
            vault = v
        } catch {
            let key = CryptoService.generateKey()
            let tmp = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("snapcut-fallback-\(UUID().uuidString).snap")
            vault = VaultManager(key: key, fileURL: tmp)
            NSLog("SnapCut: vault boot failed (\(error.localizedDescription)). Using ephemeral fallback.")
        }
    }

    private func installHotkey() {
        HotkeyService.shared.register(binding: hotkeyPreference.binding) { [weak self] in
            self?.handleHotkey()
        }
    }

    /// While a multi-step snippet is in progress, the hotkey advances to the
    /// next step (copy + paste) instead of opening search.
    private func handleHotkey() {
        if multiStepCoordinator.snippet != nil, multiStepPanel?.isVisible == true {
            // The user may have switched apps since the last step (e.g. into
            // Terminal) — paste into wherever they are now.
            PasteService.shared.rememberFrontmostApp()
            advanceMultiStep()
        } else {
            toggleSearch()
        }
    }

    private func advanceMultiStep() {
        if multiStepCoordinator.advance() {
            PasteService.shared.returnAndPaste()
        } else {
            closeMultiStep()
        }
    }

    private func closeMultiStep() {
        multiStepPanel?.orderOut(nil)
        multiStepCoordinator.reset()
    }

    // MARK: - Public actions (called from MenuBarExtra)

    func toggleSearch() {
        if let panel = searchPanel, panel.isVisible {
            panel.orderOut(nil)
            PasteService.shared.restorePreviousApp()
            return
        }
        showSearchPanel()
    }

    func showNewSnippet() {
        showManagement()
    }

    func showManagement() {
        if let win = managementWindow {
            NSApp.activate(ignoringOtherApps: true)
            win.makeKeyAndOrderFront(nil)
            return
        }
        let view = SnippetListView(vault: vault)
            .snapCutLocale(localeSettings)
        let hosting = NSHostingController(rootView: view)
        let win = NSWindow(contentViewController: hosting)
        win.title = "SnapCut"
        win.setContentSize(NSSize(width: 880, height: 580))
        win.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        win.center()
        win.isReleasedWhenClosed = false
        managementWindow = win
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    // MARK: - Search panel

    private func showSearchPanel() {
        let panel = searchPanel ?? makeSearchPanel()
        searchPanel = panel
        let view = SearchView(
            vault: vault,
            onSelect: { [weak self] snippet in
                panel.orderOut(nil)
                self?.handleSelection(snippet)
            },
            onDismiss: {
                panel.orderOut(nil)
                PasteService.shared.restorePreviousApp()
            },
            onRequestNew: { [weak self] in
                panel.orderOut(nil)
                self?.showManagement()
            }
        )
        .snapCutLocale(localeSettings)

        PanelChrome.install(
            in: panel,
            cornerRadius: 16,
            material: .hudWindow,
            hosting: NSHostingView(rootView: view)
        )
        positionCentered(panel)
        PasteService.shared.rememberFrontmostApp()
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    private func makeSearchPanel() -> NSPanel {
        let panel = FocusablePanel(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 420),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        configure(panel)
        if let observer = resignKeyObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        resignKeyObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: panel,
            queue: .main
        ) { _ in
            panel.orderOut(nil)
        }
        return panel
    }

    // MARK: - Multi-step

    private func handleSelection(_ snippet: Snippet) {
        vault.recordUsage(id: snippet.id)
        if snippet.steps.count <= 1 {
            if let step = snippet.steps.first {
                ClipboardService.shared.copy(step.content, autoClearAfter: 30)
                PasteService.shared.returnAndPaste()
            } else {
                PasteService.shared.restorePreviousApp()
            }
            return
        }
        startMultiStep(snippet)
    }

    private func startMultiStep(_ snippet: Snippet) {
        multiStepCoordinator.start(snippet)
        let panel = multiStepPanel ?? makeMultiStepPanel()
        multiStepPanel = panel
        let view = MultiStepOverlay(
            coordinator: multiStepCoordinator,
            hotkeyDisplay: hotkeyPreference.binding.display,
            onNext: { [weak self] in
                self?.advanceMultiStep()
            },
            onClose: { [weak self] in
                self?.closeMultiStep()
            }
        )
        .snapCutLocale(localeSettings)

        PanelChrome.install(
            in: panel,
            cornerRadius: 14,
            material: .hudWindow,
            hosting: NSHostingView(rootView: view)
        )
        // Size the panel to its new content *before* positioning, otherwise
        // the frame left over from the previous run puts it in the wrong spot.
        if let content = panel.contentView {
            content.layoutSubtreeIfNeeded()
            let fitting = content.fittingSize
            if fitting.width > 0, fitting.height > 0 {
                panel.setContentSize(fitting)
            }
        }
        positionBottomTrailing(panel)
        panel.orderFrontRegardless()
        // First step is already on the clipboard — drop it into the previous app.
        PasteService.shared.returnAndPaste()
    }

    private func makeMultiStepPanel() -> NSPanel {
        let panel = FocusablePanel(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 220),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        configure(panel)
        // Clicking "Next" must not steal keyboard focus from the app we paste into.
        panel.becomesKeyOnlyIfNeeded = true
        // Height changes between steps; AppKit keeps the top edge fixed, which
        // makes the overlay drift. Re-pin it to the bottom corner on resize.
        multiStepResizeObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResizeNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard panel.isVisible else { return }
                self?.positionBottomTrailing(panel)
            }
        }
        return panel
    }

    // MARK: - Window helpers

    private func configure(_ panel: NSPanel) {
        panel.isFloatingPanel = true
        // SnapCut deactivates itself after a pick; keep the overlay visible.
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isReleasedWhenClosed = false
        panel.isMovableByWindowBackground = true
    }

    private func positionCentered(_ panel: NSPanel) {
        guard let screen = NSScreen.main else { return }
        let frame = screen.visibleFrame
        let size = panel.frame.size
        let origin = NSPoint(
            x: frame.midX - size.width / 2,
            y: frame.midY - size.height / 2 + 80
        )
        panel.setFrameOrigin(origin)
    }

    private func positionBottomTrailing(_ panel: NSPanel) {
        guard let screen = NSScreen.main else { return }
        let frame = screen.visibleFrame
        let size = panel.frame.size
        let origin = NSPoint(
            x: frame.maxX - size.width - 24,
            y: frame.minY + 24
        )
        panel.setFrameOrigin(origin)
    }
}

private final class FocusablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
