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
    case openChannel(String)
    case back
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
            let appWords = appPart.lowercased().components(separatedBy: " ")
            if appWords.contains(where: { negationPrefixWords.contains($0) }) {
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
            if normalized == "quay lại" || trimmedText.lowercased() == "quay lại" {
                return .back
            }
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
            if normalized.contains("kenh len") || normalized.contains("tang kenh") || normalized.contains("kenh tiep theo") {
                return .channelUp
            }
            if normalized.contains("kenh xuong") || normalized.contains("giam kenh") || normalized.contains("kenh truoc") {
                return .channelDown
            }
        } else {
            if normalized == "go back" || trimmedText.lowercased() == "go back" {
                return .back
            }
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

        // 5. Check Channels
        let lowerText = lower
        if !lowerText.contains("tiếp theo") && !lowerText.contains("trước") && !lowerText.contains("lên") && !lowerText.contains("xuống") && !lowerText.contains("next") && !lowerText.contains("previous") && !lowerText.contains("up") && !lowerText.contains("down") {
            var channelQuery: String? = nil
            if language == "vi" {
                let prefixes = ["mở kênh số ", "chuyển kênh số ", "xem kênh số ", "mở kênh ", "chuyển kênh ", "xem kênh ", "kênh số ", "kênh "]
                for p in prefixes {
                    if lowerText.hasPrefix(p) {
                        channelQuery = String(trimmedText.dropFirst(p.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                        break
                    }
                }
                if channelQuery == nil {
                    for p in prefixes {
                        if let range = lowerText.range(of: p) {
                            let sub = String(trimmedText[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                            if !sub.isEmpty {
                                channelQuery = sub
                                break
                            }
                        }
                    }
                }
            } else {
                let prefixes = ["open channel number ", "switch to channel number ", "view channel number ", "open channel ", "switch to channel ", "view channel ", "channel number ", "channel "]
                for p in prefixes {
                    if lowerText.hasPrefix(p) {
                        channelQuery = String(trimmedText.dropFirst(p.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                        break
                    }
                }
                if channelQuery == nil {
                    for p in prefixes {
                        if let range = lowerText.range(of: p) {
                            let sub = String(trimmedText[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                            if !sub.isEmpty {
                                channelQuery = sub
                                break
                            }
                        }
                    }
                }
            }

            if let q = channelQuery, !q.isEmpty {
                return .openChannel(q)
            }
        }

        return .unknown(text)
    }

    private static let negationPrefixWords = ["đừng", "không", "chưa", "chẳng", "not", "don't", "dont", "never"]

    public static func parseAll(_ text: String, language: String = "en") -> [ParsedIntent] {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmedText.lowercased()

        // Câu mở đầu bằng phủ định thì không thực hiện vế nào
        if ["đừng ", "không ", "do not ", "don't ", "never "].contains(where: { lower.hasPrefix($0) }) {
            return [ParsedIntent(intent: .unknown(trimmedText), count: 1)]
        }

        var segments: [String] = []
        for (separator, part) in splitCommands(trimmedText) {
            guard let previous = segments.last else {
                segments.append(part)
                continue
            }
            let partLower = part.lowercased()
            let mergeSearchIntoApp = startsWithSearch(partLower) && isOpenApp(parse(previous, language: language))
            let isPartOfTitle = isSearch(previous.lowercased())
                && !startsWithSearch(partLower)
                && !partLower.hasPrefix("mở ") && !partLower.hasPrefix("open ")
                && parse(part, language: language) == .unknown(part)

            if mergeSearchIntoApp || isPartOfTitle {
                segments[segments.count - 1] = previous + separator + part
            } else {
                segments.append(part)
            }
        }

        return segments.map {
            ParsedIntent(intent: parse($0, language: language), count: extractCount(from: $0))
        }
    }

    /// Tách câu theo liên từ, giữ lại liên từ đứng trước mỗi phần để ghép lại khi cần
    private static func splitCommands(_ text: String) -> [(String, String)] {
        let separators = [" sau đó ", " và ", " rồi ", " and ", " then "]
        var result: [(String, String)] = []
        var rest = text[...]
        var previousSeparator = ""
        while true {
            let next = separators
                .compactMap { rest.range(of: $0, options: .caseInsensitive) }
                .min { $0.lowerBound < $1.lowerBound }
            let part = String(next.map { rest[..<$0.lowerBound] } ?? rest)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !part.isEmpty {
                result.append((previousSeparator, part))
            }
            guard let range = next else { return result }
            previousSeparator = String(rest[range])
            rest = rest[range.upperBound...]
        }
    }

    private static func startsWithSearch(_ lower: String) -> Bool {
        ["tìm ", "search ", "find "].contains { lower.hasPrefix($0) }
    }

    private static func isSearch(_ lower: String) -> Bool {
        startsWithSearch(lower) || [" tìm ", " search ", " find "].contains { lower.contains($0) }
    }

    private static func isOpenApp(_ intent: VoiceIntent) -> Bool {
        if case .openApp = intent { return true }
        return false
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
        let leading = ["cho tôi ", "giúp tôi ", "bộ phim ", "phim ", "for me ", "the movie ", "movie ", "film "]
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
