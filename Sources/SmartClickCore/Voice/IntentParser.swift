import Foundation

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
        let lower = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        // 1. Check Apps from ChannelCatalog (all 9 apps + keywords)
        let apps = ChannelCatalog.loadChannels()
        for app in apps {
            if lower.contains(app.name.lowercased()) {
                return .openApp(app.appId.replacingOccurrences(of: "app:", with: ""))
            }
            for keyword in app.keywords {
                if lower.contains(keyword.lowercased()) {
                    return .openApp(app.appId.replacingOccurrences(of: "app:", with: ""))
                }
            }
        }

        // 2. Check System Intents
        if language == "vi" {
            if lower.contains("tăng âm lượng") || lower.contains("to lên") || lower.contains("lớn lên") || lower.contains("vặn to") {
                return .volumeUp
            }
            if lower.contains("giảm âm lượng") || lower.contains("nhỏ xuống") || lower.contains("vặn nhỏ") {
                return .volumeDown
            }
            if lower.contains("tắt tiếng") || lower.contains("mute") || lower.contains("im lặng") || lower.contains("không tiếng") {
                return .mute
            }
            if lower.contains("về trang chủ") || lower.contains("màn hình chính") || lower.contains("trang chủ") || lower.contains("home") {
                return .home
            }
            if lower.contains("kênh lên") || lower.contains("tăng kênh") || lower.contains("chuyển kênh lên") {
                return .channelUp
            }
            if lower.contains("kênh xuống") || lower.contains("giảm kênh") || lower.contains("chuyển kênh xuống") {
                return .channelDown
            }
        } else {
            if lower.contains("volume up") || lower.contains("louder") || lower.contains("turn up") {
                return .volumeUp
            }
            if lower.contains("volume down") || lower.contains("quieter") || lower.contains("turn down") {
                return .volumeDown
            }
            if lower.contains("mute") || lower.contains("silence") {
                return .mute
            }
            if lower.contains("home") || lower.contains("main menu") {
                return .home
            }
            if lower.contains("channel up") || lower.contains("next channel") {
                return .channelUp
            }
            if lower.contains("channel down") || lower.contains("previous channel") {
                return .channelDown
            }
        }

        return .unknown(text)
    }
}
