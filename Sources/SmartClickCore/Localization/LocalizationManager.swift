#if canImport(SwiftUI)
import Foundation
import Combine

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case vietnamese = "vi"
    case arabic = "ar"
    case german = "de"
    case spanish = "es"
    case french = "fr"
    case hindi = "hi"
    case indonesian = "id"
    case italian = "it"
    case japanese = "ja"
    case korean = "ko"
    case dutch = "nl"
    case polish = "pl"
    case portuguese = "pt-BR"
    case russian = "ru"
    case thai = "th"
    case turkish = "tr"
    case chinese = "zh-CN"

    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .english: return "English"
        case .vietnamese: return "Tiếng Việt"
        case .arabic: return "العربية"
        case .german: return "Deutsch"
        case .spanish: return "Español"
        case .french: return "Français"
        case .hindi: return "Hindi"
        case .indonesian: return "Bahasa Indonesia"
        case .italian: return "Italiano"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .dutch: return "Nederlands"
        case .polish: return "Polski"
        case .portuguese: return "Português (Brasil)"
        case .russian: return "Русский"
        case .thai: return "ไทย"
        case .turkish: return "Türkçe"
        case .chinese: return "简体中文"
        }
    }
}

@MainActor
public class LocalizationManager: ObservableObject {
    public static let shared = LocalizationManager()
    @Published public var currentLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: "app_language")
        }
    }

    private var dictionaries: [String: [String: String]] = [:]

    private init() {
        for lang in AppLanguage.allCases {
            let resName = lang.rawValue.replacingOccurrences(of: "-", with: "_")
            if let url = Bundle.module.url(forResource: resName, withExtension: "json"),
               let data = try? Data(contentsOf: url),
               let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
                dictionaries[lang.rawValue] = dict
            }
        }

        if let saved = UserDefaults.standard.string(forKey: "app_language"),
           let lang = AppLanguage(rawValue: saved) {
            self.currentLanguage = lang
        } else {
            let pref = Locale.preferredLanguages.first ?? "en"
            let lower = pref.lowercased()
            let matched: AppLanguage
            if lower.starts(with: "zh") {
                matched = .chinese
            } else if lower.starts(with: "pt") {
                matched = .portuguese
            } else {
                matched = AppLanguage.allCases.first { lower.starts(with: $0.rawValue.lowercased()) } ?? .english
            }
            self.currentLanguage = matched
        }
    }

    public func localized(_ key: String, _ args: CVarArg...) -> String {
        let langKey = currentLanguage.rawValue
        var template = dictionaries[langKey]?[key] ?? dictionaries["en"]?[key] ?? key
        if !args.isEmpty {
            template = String(format: template, arguments: args)
        }
        return template
    }
}
#endif
