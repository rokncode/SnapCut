import AppKit
import Carbon.HIToolbox

@MainActor
final class HotkeyService {
    static let shared = HotkeyService()

    nonisolated(unsafe) private var hotKeyRef: EventHotKeyRef?
    nonisolated(unsafe) private var handler: EventHandlerRef?
    nonisolated(unsafe) private var callback: (() -> Void)?

    private(set) var currentBinding: HotkeyBinding?

    private init() {}

    /// Register or re-register the hotkey. Subsequent calls replace the prior
    /// registration; the action is captured on first call and reused when
    /// only the binding changes (use `apply(_:)` for that).
    func register(binding: HotkeyBinding, action: @escaping () -> Void) {
        callback = action
        apply(binding)
    }

    /// Replace just the key combination, keeping the previously registered
    /// action.
    func apply(_ binding: HotkeyBinding) {
        unregister(keepCallback: true)
        currentBinding = binding

        let hotKeyID = EventHotKeyID(signature: OSType(0x534E4350) /* 'SNCP' */, id: 1)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            binding.keyCode,
            binding.carbonModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        guard status == noErr else { return }
        hotKeyRef = ref

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let svc = Unmanaged<HotkeyService>.fromOpaque(userData).takeUnretainedValue()
                Task { @MainActor in svc.callback?() }
                return noErr
            },
            1, &eventType, selfPtr, &handler
        )
    }

    func unregister(keepCallback: Bool = false) {
        if let ref = hotKeyRef { UnregisterEventHotKey(ref) }
        if let h = handler { RemoveEventHandler(h) }
        hotKeyRef = nil
        handler = nil
        currentBinding = nil
        if !keepCallback { callback = nil }
    }

    deinit {
        if let ref = hotKeyRef { UnregisterEventHotKey(ref) }
        if let h = handler { RemoveEventHandler(h) }
    }
}
