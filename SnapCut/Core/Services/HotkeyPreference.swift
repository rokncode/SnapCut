import Foundation
import Observation

@MainActor
@Observable
final class HotkeyPreference {
    static let shared = HotkeyPreference()

    private let storageKey = "SnapCutHotkeyBinding"

    var binding: HotkeyBinding {
        didSet { persist() }
    }

    private init() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let b = try? JSONDecoder().decode(HotkeyBinding.self, from: data) {
            self.binding = b
        } else {
            self.binding = .default
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(binding) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }
}
