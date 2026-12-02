import Combine
import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case simplifiedChinese = "zh-Hans"
    case german = "de"
    case english = "en"

    var id: String { rawValue }
}

struct L10nPhrase: Equatable {
    let key: String
    let args: [String]

    init(_ key: String, _ args: [String] = []) {
        self.key = key
        self.args = args
    }

    var localized: String {
        if args.isEmpty {
            return LanguageManager.string(key)
        }
        return LanguageManager.format(key, args: args)
    }
}

final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    // Start upgrades from the Chinese default, even if an older install followed the system.
    private static let storageKey = "scannerInterfaceLanguage"
    private static let localizationBundles: [AppLanguage: Bundle] = {
        guard let resources = Bundle.main.resourceURL else { return [:] }
        return Dictionary(uniqueKeysWithValues: AppLanguage.allCases.compactMap { language in
            guard language != .system,
                  let bundle = Bundle(url: resources.appendingPathComponent(language.rawValue + ".lproj", isDirectory: true))
            else { return nil }
            return (language, bundle)
        })
    }()
    private static let lock = NSLock()
    private static var _activeSelection: AppLanguage = {
        let saved = UserDefaults.standard.string(forKey: storageKey)
        return saved.flatMap(AppLanguage.init(rawValue:)) ?? .simplifiedChinese
    }()

    @Published var selection: AppLanguage {
        didSet {
            guard selection != oldValue else { return }
            Self.lock.withLock {
                Self._activeSelection = selection
            }
            UserDefaults.standard.set(selection.rawValue, forKey: Self.storageKey)
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.storageKey)
        let initial = saved.flatMap(AppLanguage.init(rawValue:)) ?? .simplifiedChinese
        Self.lock.withLock {
            Self._activeSelection = initial
        }
        self.selection = initial
    }

    private static var activeSelection: AppLanguage {
        lock.withLock { _activeSelection }
    }

    var locale: Locale {
        switch selection {
        case .system:
            return .autoupdatingCurrent
        case .german:
            return Locale(identifier: "de")
        case .simplifiedChinese:
            return Locale(identifier: "zh-Hans")
        case .english:
            return Locale(identifier: "en")
        }
    }

    static var currentLocale: Locale {
        switch activeSelection {
        case .system:
            return .autoupdatingCurrent
        case .german:
            return Locale(identifier: "de")
        case .simplifiedChinese:
            return Locale(identifier: "zh-Hans")
        case .english:
            return Locale(identifier: "en")
        }
    }

    static var isGerman: Bool {
        switch activeSelection {
        case .german:
            return true
        case .english, .simplifiedChinese:
            return false
        case .system:
            return Bundle.main.preferredLocalizations.first?.hasPrefix("de") == true
        }
    }

    static var isSimplifiedChinese: Bool {
        switch activeSelection {
        case .simplifiedChinese:
            return true
        case .english, .german:
            return false
        case .system:
            return Bundle.main.preferredLocalizations.first == "zh-Hans"
        }
    }

    static func savedSessionNote(_ note: String) -> String {
        guard isSimplifiedChinese else { return note }
        let closed = "Capture session closed; not resumable. "
        let stopped = "Kamera beendet: "
        if note.hasPrefix(closed) {
            let reason = String(note.dropFirst(closed.count))
            if reason.hasPrefix(stopped) {
                return string(closed) + format("Camera stopped: %@", String(reason.dropFirst(stopped.count)))
            }
            return string(closed) + string(reason)
        }
        return string(note)
    }

    static var currentBundle: Bundle {
        localizationBundles[activeSelection] ?? .main
    }

    static func string(_ key: String) -> String {
        currentBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    static func format(_ key: String, _ arguments: CVarArg...) -> String {
        format(key, args: arguments)
    }

    static func format(_ key: String, args: [CVarArg]) -> String {
        let template = string(key)
        return String(format: template, locale: currentLocale, arguments: args)
    }
}

func L(_ key: String) -> String {
    LanguageManager.string(key)
}

func L(_ key: String, _ arguments: CVarArg...) -> String {
    LanguageManager.format(key, args: arguments)
}
