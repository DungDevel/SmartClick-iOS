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

public struct ParsedIntent: Equatable, Sendable {
    public let intent: VoiceIntent
    public let count: Int

    public init(intent: VoiceIntent, count: Int = 1) {
        self.intent = intent
        self.count = count
    }
}

public struct IntentParser {
    public static func parse(_ text: String, language: String = "en") -> VoiceIntent {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmedText.lowercased()

        // 0. Check explicit leading negation (e.g. "đừng mở Netflix", "không tăng...")
        if lower.hasPrefix("đừng ") || lower.hasPrefix("không ") || lower.hasPrefix("do not ") || lower.hasPrefix("don't ") || lower.hasPrefix("never ") {
            return .unknown(text)
        }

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

        // 2. Check Negation
        let normalized = TextNormalizer.normalize(trimmedText)
        let words = normalized.components(separatedBy: " ")
        let negationWords = ["khong", "chang", "dung", "chua", "not", "dont", "never", "no"]
        let hasNegation = words.contains { word in
            negationWords.contains(word)
        }
        if hasNegation {
            return .unknown(text)
        }

        // 3. System Intents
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

        // 4. Check Apps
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

    public static func parseAll(_ text: String, language: String = "en") -> [ParsedIntent] {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmedText.lowercased()

        let isSearchCommand = lower.contains(" tìm ") || lower.contains(" tìm kiếm ") || lower.hasPrefix("tìm ") || lower.hasPrefix("tìm kiếm ") ||
                              lower.contains(" search ") || lower.contains(" search for ") || lower.contains(" find ") || lower.hasPrefix("search ") || lower.hasPrefix("find ")

        if isSearchCommand {
            let count = extractCount(from: trimmedText)
            let intent = parse(trimmedText, language: language)
            return [ParsedIntent(intent: intent, count: count)]
        }

        let separators = [" và ", " rồi ", " sau đó ", " and ", " then "]
        var chunks = [trimmedText]
        for sep in separators {
            var newChunks: [String] = []
            for chunk in chunks {
                let parts = chunk.components(separatedBy: sep)
                for part in parts {
                    let p = part.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !p.isEmpty {
                        newChunks.append(p)
                    }
                }
            }
            chunks = newChunks
        }

        var results: [ParsedIntent] = []
        for chunk in chunks {
            let count = extractCount(from: chunk)
            let intent = parse(chunk, language: language)
            results.append(ParsedIntent(intent: intent, count: count))
        }

        return results
    }

    private static func extractCount(from text: String) -> Int {
        let lower = text.lowercased()
        let units = ["lần", "nấc", "times"]
        for unit in units {
            guard let range = lower.range(of: unit) else { continue }
            let prefix = String(lower[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let words = prefix.components(separatedBy: .whitespacesAndNewlines)
            guard let lastWord = words.last else { continue }

            if let num = Int(lastWord) {
                return min(max(num, 1), 20)
            }

            let map: [String: Int] = [
                "một": 1, "one": 1,
                "hai": 2, "two": 2,
                "ba": 3, "three": 3,
                "bốn": 4, "four": 4,
                "năm": 5, "five": 5,
                "sáu": 6, "six": 6,
                "bảy": 7, "seven": 7,
                "tám": 8, "eight": 8,
                "chín": 9, "nine": 9,
                "mười": 10, "ten": 10,
                "mười một": 11, "eleven": 11,
                "mười hai": 12, "twelve": 12,
                "mười ba": 13, "thirteen": 13,
                "mười bốn": 14, "fourteen": 14,
                "mười lăm": 15, "fifteen": 15,
                "mười sáu": 16, "sixteen": 16,
                "mười bảy": 17, "seventeen": 17,
                "mười tám": 18, "eighteen": 18,
                "mười chín": 19, "nineteen": 19,
                "hai mươi": 20, "twenty": 20
            ]

            if words.count >= 2 {
                let twoWords = "\(words[words.count-2]) \(lastWord)"
                if let val = map[twoWords] {
                    return min(max(val, 1), 20)
                }
            }

            if let val = map[lastWord] {
                return min(max(val, 1), 20)
            }
        }
        return 1
    }

    private static func cleanQuery(_ query: String) -> String {
        var q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefixesToStrip = ["cho tôi ", "giúp tôi ", "bộ phim ", "phim ", "for me ", "movie ", "film "]
        for p in prefixesToStrip {
            if q.lowercased().hasPrefix(p) {
                q = String(q[q.index(q.startIndex, offsetBy: p.count)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return q
    }
}
