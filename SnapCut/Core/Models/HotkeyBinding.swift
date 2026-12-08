import Foundation
import AppKit
import Carbon.HIToolbox

struct HotkeyBinding: Codable, Hashable, Sendable {
    var keyCode: UInt32
    var carbonModifiers: UInt32
    var keyDisplay: String

    static let `default` = HotkeyBinding(
        keyCode: UInt32(kVK_Space),
        carbonModifiers: UInt32(optionKey),
        keyDisplay: "Space"
    )

    init(keyCode: UInt32, carbonModifiers: UInt32, keyDisplay: String) {
        self.keyCode = keyCode
        self.carbonModifiers = carbonModifiers
        self.keyDisplay = keyDisplay
    }

    /// Construct from a NSEvent captured during recording. Returns nil if the
    /// combo is unbindable (no modifier, or modifier-only press).
    init?(event: NSEvent) {
        let cleaned = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var carbon: UInt32 = 0
        if cleaned.contains(.command)  { carbon |= UInt32(cmdKey) }
        if cleaned.contains(.shift)    { carbon |= UInt32(shiftKey) }
        if cleaned.contains(.option)   { carbon |= UInt32(optionKey) }
        if cleaned.contains(.control)  { carbon |= UInt32(controlKey) }
        guard carbon != 0 else { return nil }

        let display = HotkeyBinding.displayName(forKeyCode: Int(event.keyCode), event: event)
        guard !display.isEmpty else { return nil }

        self.keyCode = UInt32(event.keyCode)
        self.carbonModifiers = carbon
        self.keyDisplay = display
    }

    var modifierGlyphs: String {
        var s = ""
        if carbonModifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if carbonModifiers & UInt32(optionKey)  != 0 { s += "⌥" }
        if carbonModifiers & UInt32(shiftKey)   != 0 { s += "⇧" }
        if carbonModifiers & UInt32(cmdKey)     != 0 { s += "⌘" }
        return s
    }

    var display: String {
        modifierGlyphs + keyDisplay
    }

    private static func displayName(forKeyCode keyCode: Int, event: NSEvent) -> String {
        switch keyCode {
        case kVK_Space:        return "Space"
        case kVK_Return:       return "↩"
        case kVK_Tab:          return "⇥"
        case kVK_Escape:       return "⎋"
        case kVK_Delete:       return "⌫"
        case kVK_ForwardDelete: return "⌦"
        case kVK_LeftArrow:    return "←"
        case kVK_RightArrow:   return "→"
        case kVK_UpArrow:      return "↑"
        case kVK_DownArrow:    return "↓"
        case kVK_F1:  return "F1";  case kVK_F2:  return "F2"
        case kVK_F3:  return "F3";  case kVK_F4:  return "F4"
        case kVK_F5:  return "F5";  case kVK_F6:  return "F6"
        case kVK_F7:  return "F7";  case kVK_F8:  return "F8"
        case kVK_F9:  return "F9";  case kVK_F10: return "F10"
        case kVK_F11: return "F11"; case kVK_F12: return "F12"
        default:
            if let chars = event.charactersIgnoringModifiers, !chars.isEmpty {
                return chars.uppercased()
            }
            return ""
        }
    }
}
