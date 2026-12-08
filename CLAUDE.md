# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

SnapCut is a sandboxed, menu-bar-only macOS SwiftUI app (bundle id `talabye.SnapCut`) for managing **encrypted, searchable text snippets**. Users summon a Spotlight-style search panel with **⌥Space**, pick a snippet, and the content is copied to the clipboard. Multi-step snippets (e.g. "ssh command" → "password") show a small overlay that walks through each step. Vault is encrypted with AES-256-GCM (CryptoKit); master key lives in the Keychain. The product plan is in Arabic in `SnapCut_Plan.md`.

For richer architecture context, the user-level skill **`snapcut`** has the full playbook (see `~/.claude/skills/snapcut/SKILL.md`). It auto-loads when triggers like "SnapCut", "vault", "MultiStepCoordinator", etc. appear.

## Build & test commands

No SwiftPM, Podfile, or Makefile — everything goes through `xcodebuild` against `SnapCut.xcodeproj` from the repo root.

```bash
# Build the app (Debug)
xcodebuild -project SnapCut.xcodeproj -scheme SnapCut -configuration Debug build

# Unit tests only (Swift Testing — fast, no UI permission required)
xcodebuild -project SnapCut.xcodeproj -scheme SnapCut -destination 'platform=macOS' \
  test -only-testing:SnapCutTests

# Single Swift Testing test
xcodebuild -project SnapCut.xcodeproj -scheme SnapCut -destination 'platform=macOS' \
  test -only-testing:SnapCutTests/CryptoServiceTests/roundTrip
```

`SnapCutTests` uses **Swift Testing** (`import Testing`, `@Test`, `#expect`). `SnapCutUITests` uses XCTest and requires the test runner to have **Accessibility permission** in System Settings → Privacy & Security; on machines without that grant it fails with "Not authorized for performing UI testing actions" — that's environmental, not a code regression.

## Project layout

```
SnapCut/
├── SnapCutApp.swift         # @main + MenuBarExtra wiring
├── App/AppDelegate.swift    # Boots vault + hotkey, owns floating NSPanels and management window
├── Core/
│   ├── Models/              # Snippet, Step, CopyBehavior — Codable value types
│   ├── Crypto/              # CryptoService (AES-GCM), KeychainStore, VaultManager
│   └── Services/            # SearchService, ClipboardService, HotkeyService, MultiStepCoordinator
├── UI/
│   ├── Search/              # SearchView (Spotlight-style), SearchResultRow
│   ├── MultiStep/           # MultiStepOverlay, StepIndicator
│   ├── Management/          # SnippetListView, SnippetEditorView, StepEditorView
│   └── Components/          # StepBadge
├── Extensions/              # View+GlassEffect (`.snapCutGlass(...)` modifier)
└── Assets.xcassets
```

The targets use **`PBXFileSystemSynchronizedRootGroup`**, so any `.swift` file dropped under `SnapCut/`, `SnapCutTests/`, or `SnapCutUITests/` is auto-included in its target. **Do not hand-edit `project.pbxproj` to register source files** — only edit it for build settings, new targets, or SwiftPM dependencies.

## Architectural decisions worth knowing

These aren't obvious from reading the code in isolation:

1. **Whole-vault encryption.** The plan mentions per-field encryption; the implementation encrypts the **entire JSON blob** with one AES-GCM seal per save (atomic write). Models hold plain `String`. If you reintroduce per-field encryption, you must change the model, `VaultManager.save/load`, and the editor's `SecureField` binding together — touching one without the others corrupts vaults silently.

2. **Carbon hotkeys, not `NSEvent` global monitors.** `HotkeyService` uses `Carbon.HIToolbox`'s `RegisterEventHotKey` because it works in a sandboxed app **without Accessibility permission**. Switching to `NSEvent.addGlobalMonitorForEvents` would force the user to grant Accessibility — defeating the design. The C callback can't capture `self`, so the service uses an `Unmanaged<HotkeyService>` pointer and `Task { @MainActor in svc.callback?() }` to hop back; the three Carbon-related properties are `nonisolated(unsafe)` for that reason.

3. **`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`.** Everything in the app target is implicitly `@MainActor`. `CryptoService`, `KeychainStore`, `SearchService`, and the `JSONEncoder.snapCut` / `JSONDecoder.snapCut` helpers are explicitly marked `nonisolated` because tests and background contexts depend on it. `VaultManager` and `MultiStepCoordinator` stay `@MainActor @Observable` since they own UI-facing state.

4. **`Snippet.snippetDescription`, not `description`.** The Swift field is renamed to avoid shadowing `CustomStringConvertible.description`. The JSON wire format keeps the friendly key via `CodingKeys`. Same pattern applies if you ever add fields named `hash`, `debugDescription`, etc.

5. **`FocusablePanel` for floating windows.** `NSPanel` with `.nonactivatingPanel` doesn't reliably accept SwiftUI text input. `AppDelegate.swift` defines a `FocusablePanel` subclass that overrides `canBecomeKey` to return `true`. Reuse it for any new floating panel that needs text entry.

6. **Menu-bar-only app.** `NSApp.setActivationPolicy(.accessory)` + `MenuBarExtra` — no Dock icon, no main `WindowGroup`. Adding a `WindowGroup` scene would give the app a Dock icon and break the UX. Use `Settings { ... }` if you need a Settings window.

7. **RTL by default.** Views set `.environment(\.layoutDirection, .rightToLeft)` because the product is Arabic-first. Don't hand-mirror layouts.

8. **Liquid Glass.** Use the `.snapCutGlass(cornerRadius:)` modifier in `Extensions/View+GlassEffect.swift` — don't reach for ad-hoc `.ultraThinMaterial` stacks.

## Swift / Xcode build settings to know

- `SWIFT_VERSION = 5.0`, but with Swift 6 concurrency upcoming-features enabled (`InferSendableFromCaptures`, `GlobalActorIsolatedTypesUsability`, etc.) — code compiles strictly.
- `MACOSX_DEPLOYMENT_TARGET = 26.4`, SDK `macosx`. Don't lower without reason.
- `ENABLE_APP_SANDBOX = YES`, `ENABLE_HARDENED_RUNTIME = YES`, `ENABLE_USER_SELECTED_FILES = readonly`. `REGISTER_APP_GROUPS = YES` is set but no group identifiers are configured yet.
- Localization uses string catalogs (`LOCALIZATION_PREFERS_STRING_CATALOGS = YES`); prefer `.xcstrings` over `.strings`.
- Asset symbol generation is on; reference colors/images via the generated `Color`/`Image` symbols rather than string literals.

## Things to avoid

- Don't access `vault.snap` outside `VaultManager`. The atomic-write + decrypt-on-load contract is the only thing keeping the file consistent.
- Don't `print` or log step contents — they may be sensitive (passwords, keys).
- Don't drop the `nonisolated` markers on `CryptoService` / `KeychainStore` / `SearchService`; tests and Carbon callbacks depend on them.
- Don't add `NSEvent` global monitors for shortcuts — see decision #2.
