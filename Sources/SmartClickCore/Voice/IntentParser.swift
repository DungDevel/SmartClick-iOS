import Foundation

public struct TextNormalizer {
    public static func normalize(_ text: String) -> String {
        let lowercase = text.lowercased()
        let folded = lowercase.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let cleaned = folded.components(separatedBy: CharacterSet.punctuationCharacters).joined(separator: "")
        let components = cleaned.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return components.joined(separator: " ")
    }
}

public enum VoiceIntent: Equatable, Sendable {
    case volumeUp
    case volumeDown
    case mute
    case home
    case channelUp
    case channelDown
    case openApp(String)
    case unknown(String)
}

public struct IntentParser {
    public static func parse(_ text: String, language: String = "en") -> VoiceIntent {
        let normalized = TextNormalizer.normalize(text)
        let words = normalized.components(separatedBy: " ")

        // Check negation
        let negationWords = ["khong", "chang", "dung", "cho", "not", "dont", "no", "never"]
        let hasNegation = words.contains { negationWords.contains($0) }
        if hasNegation {
            return .unknown(text)
        }

        // 1. Check Apps first
        let apps = ChannelCatalog.loadChannels()
        for app in apps {
            if normalized.contains(app.name.lowercased().folding(options: [.diacriticInsensitive], locale: .current)) {
                return .openApp(app.appId.replacingOccurrences(of: "app:", with: ""))
            }
            for keyword in app.keywords {
                let normKeyword = TextNormalizer.normalize(keyword)
                if words.contains(where: { $0 == normKeyword }) || normalized.contains(normKeyword) {
                    return .openApp(app.appId.replacingOccurrences(of: "app:", with: ""))
                }
            }
        }

        // 2. System Intents in specific evaluation order
        if language == "vi" {
            if (normalized.contains("tang") && normalized.contains("am luong")) || normalized.contains("to len") || normalized.contains("lon len") || normalized.contains("van to") {
                return .volumeUp
            }
            if (normalized.contains("giam") && normalized.contains("am luong")) || normalized.contains("nho xuong") || normalized.contains("van nho") {
                return .volumeDown
            }
            if normalized.contains("tat tieng") || normalized.contains("mute") || normalized.contains("im lang") || normalized.contains("khong tieng") {
                return .mute
            }
            if normalized.contains("trang chu") || normalized.contains("man hinh chinh") || normalized.contains("home") {
                return .home
            }
            if normalized.contains("kenh len") || normalized.contains("tang kenh") {
                return .channelUp
            }
            if normalized.contains("kenh xuong") || normalized.contains("giam kenh") {
                return .channelDown
            }
        } else {
            if normalized.contains("volume up") || normalized.contains("louder") || normalized.contains("turn up") {
                return .volumeUp
            }
            if normalized.contains("volume down") || normalized.contains("quieter") || normalized.contains("turn down") {
                return .volumeDown
            }
            if normalized.contains("mute") || normalized.contains("silence") {
                return .mute
            }
            if normalized.contains("home") || normalized.contains("main menu") {
                return .home
            }
            if normalized.contains("channel up") || normalized.contains("next channel") {
                return .channelUp
            }
            if normalized.contains("channel down") || normalized.contains("previous channel") {
                return .channelDown
            }
        }

        return .unknown(text)
    }
}
