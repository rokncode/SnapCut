import Foundation
import SwiftUI
import Observation

@MainActor
@Observable
final class LocaleSettings {
    static let shared = LocaleSettings()

    enum Language: String, CaseIterable, Identifiable {
        case system
        case arabic
        case english

        var id: String { rawValue }

        var localeIdentifier: String? {
            switch self {
            case .system: return nil
            case .arabic: return "ar"
            case .english: return "en"
            }
        }

        var nativeLabel: String {
            switch self {
            case .system: return String(localized: "Follow System")
            case .arabic: return "العربية"
            case .english: return "English"
            }
        }
    }

    private let storageKey = "SnapCutLanguage"

    var current: Language {
        didSet {
            UserDefaults.standard.set(current.rawValue, forKey: storageKey)
            applyAppleLanguagesOverride()
        }
    }

    var locale: Locale {
        if let id = current.localeIdentifier { return Locale(identifier: id) }
        return .current
    }

    var layoutDirection: LayoutDirection {
        let langCode: String
        if let id = current.localeIdentifier {
            langCode = id
        } else {
            langCode = Locale.current.language.languageCode?.identifier ?? "en"
        }
        let lang = Locale.Language(identifier: langCode)
        return lang.characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    private init() {
        let raw = UserDefaults.standard.string(forKey: storageKey) ?? Language.system.rawValue
        current = Language(rawValue: raw) ?? .system
    }

    private func applyAppleLanguagesOverride() {
        if let id = current.localeIdentifier {
            UserDefaults.standard.set([id], forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        }
    }
}

extension View {
    func snapCutLocale(_ settings: LocaleSettings) -> some View {
        self
            .environment(\.locale, settings.locale)
            .environment(\.layoutDirection, settings.layoutDirection)
    }
}
