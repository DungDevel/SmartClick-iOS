import Foundation

public struct TextNormalizer {
    public static func normalize(_ text: String) -> String {
        let lowercase = text.lowercased()
        let replaced = lowercase.replacingOccurrences(of: "đ", with: "d")
        let folded = replaced.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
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
    case openAppAndSearch(app: String, query: String)
    case search(String)
    case unknown(String)
}

public struct IntentParser {
    public static func parse(_ text: String, language: String = "en") -> VoiceIntent {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmedText.lowercased()

        // 1. Extract Search Query / Compound Search FIRST
        let searchKeywordsVi = ["và tìm kiếm ", "và tìm ", " tìm kiếm ", " tìm "]
        let searchKeywordsEn = [" and search for ", " and search ", " and find ", " search for ", " search ", " find "]

        var matchedSearchKeyword: String? = nil
        for kw in searchKeywordsVi + searchKeywordsEn {
            if lower.contains(kw) {
                matchedSearchKeyword = kw
                break
            }
        }

        let startsWithSearchVi = lower.hasPrefix("tìm ") || lower.hasPrefix("tìm kiếm ")
        let startsWithSearchEn = lower.hasPrefix("search for ") || lower.hasPrefix("search ") || lower.hasPrefix("find ")

        if let kw = matchedSearchKeyword {
            guard let range = trimmedText.range(of: kw, options: .caseInsensitive) else {
                return .unknown(text)
            }
            let appPart = String(trimmedText[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let appWords = TextNormalizer.normalize(appPart).components(separatedBy: " ")
            if appWords.contains(where: { ["khong", "chang", "dung", "chua", "not", "dont", "never"].contains($0) }) {
                return .unknown(text)
            }
            let rawQuery = String(trimmedText[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanedQuery = cleanQuery(rawQuery)

            let apps = ChannelCatalog.loadChannels()
            var foundAppId: String? = nil
            let appLower = appPart.lowercased()
            for app in apps {
                if appLower.contains(app.name.lowercased()) {
                    foundAppId = app.appId.replacingOccurrences(of: "app:", with: "")
                    break
                }
                for kwd in app.keywords {
                    if appLower.contains(kwd.lowercased()) {
                        foundAppId = app.appId.replacingOccurrences(of: "app:", with: "")
                        break
                    }
                }
                if foundAppId != nil { break }
            }

            if let appId = foundAppId, !cleanedQuery.isEmpty {
                return .openAppAndSearch(app: appId, query: cleanedQuery)
            } else if !cleanedQuery.isEmpty {
                return .search(cleanedQuery)
            }
        } else if startsWithSearchVi || startsWithSearchEn {
            let prefix = startsWithSearchVi ? (lower.hasPrefix("tìm kiếm ") ? "tìm kiếm " : "tìm ") : (lower.hasPrefix("search for ") ? "search for " : (lower.hasPrefix("search ") ? "search " : "find "))
            let index = trimmedText.index(trimmedText.startIndex, offsetBy: prefix.count)
            let rawQuery = String(trimmedText[index...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanedQuery = cleanQuery(rawQuery)
            if !cleanedQuery.isEmpty {
                return .search(cleanedQuery)
            }
        }

        // 2. Check Negation (AFTER search extraction, so "không lối thoát" is not blocked by negation)
        let normalized = TextNormalizer.normalize(trimmedText)
        let words = normalized.components(separatedBy: " ")
        let negationWords = ["khong", "chang", "dung", "chua", "not", "dont", "never", "no"]
        let hasNegation = words.contains { word in
            negationWords.contains(word)
        }
        if hasNegation {
            return .unknown(text)
        }

        // 3. System Intents (BEFORE app opening)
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

        // 4. Check Apps (LAST)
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

        return .unknown(text)
    }

    private static func cleanQuery(_ query: String) -> String {
        var q = query
        let leading = ["cho tôi ", "giúp tôi ", "bộ phim ", "phim ", "for me ", "the movie ", "movie "]
        var removed = true
        while removed {
            removed = false
            for f in leading {
                if let range = q.range(of: f, options: [.caseInsensitive, .anchored]) {
                    q.removeSubrange(range)
                    removed = true
                }
            }
        }
        for s in [" cho tôi", " giúp tôi", " for me"] {
            if let range = q.range(of: s, options: [.caseInsensitive, .anchored, .backwards]) {
                q.removeSubrange(range)
            }
        }
        return q.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
