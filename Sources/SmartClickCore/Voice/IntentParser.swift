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

        if language == "vi" {
            if lower.contains("tăng âm lượng") || lower.contains("to lên") || lower.contains("lớn lên") {
                return .volumeUp
            }
            if lower.contains("giảm âm lượng") || lower.contains("nhỏ xuống") {
                return .volumeDown
            }
            if lower.contains("tắt tiếng") || lower.contains("mute") || lower.contains("im lặng") {
                return .mute
            }
            if lower.contains("về trang chủ") || lower.contains("màn hình chính") || lower.contains("home") {
                return .home
            }
            if lower.contains("kênh lên") || lower.contains("tăng kênh") {
                return .channelUp
            }
            if lower.contains("kênh xuống") || lower.contains("giảm kênh") {
                return .channelDown
            }
            if lower.contains("mở youtube") || lower.contains("youtube") {
                return .openApp("youtube")
            }
            if lower.contains("mở netflix") || lower.contains("netflix") {
                return .openApp("netflix")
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
            if lower.contains("open youtube") || lower.contains("youtube") {
                return .openApp("youtube")
            }
            if lower.contains("open netflix") || lower.contains("netflix") {
                return .openApp("netflix")
            }
        }

        return .unknown(text)
    }
}
