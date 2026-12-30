import Foundation
#if canImport(Combine)
import Combine
public class TvChannelStoreBase: ObservableObject, @unchecked Sendable {
    public init() {}
}
#else
public class TvChannelStoreBase: @unchecked Sendable {
    public init() {}
}
#endif

public final class TvChannelStore: TvChannelStoreBase, @unchecked Sendable {
    public static let shared = TvChannelStore()
    private let userDefaultsKey = "saved_tv_channels_list"

    #if canImport(Combine)
    @Published public var channels: [TvChannel] {
        didSet {
            saveToUserDefaults()
        }
    }
    #else
    public var channels: [TvChannel] {
        didSet {
            saveToUserDefaults()
        }
    }
    #endif

    public override init() {
        #if canImport(Foundation)
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey),
           let decoded = try? JSONDecoder().decode([TvChannel].self, from: data) {
            self.channels = decoded
        } else {
            self.channels = []
        }
        #else
        self.channels = []
        #endif
        super.init()
    }

    private func saveToUserDefaults() {
        #if canImport(Foundation)
        if let encoded = try? JSONEncoder().encode(channels) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
        #endif
    }

    public func addChannel(name: String, number: Int) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, number >= 1, number <= 9999 else { return }
        var current = channels
        let normalizedNew = TvChannelStore.normalizeChannelName(trimmedName)
        if let index = current.firstIndex(where: { TvChannelStore.normalizeChannelName($0.name) == normalizedNew }) {
            current[index].name = trimmedName
            current[index].number = number
        } else {
            current.append(TvChannel(name: trimmedName, number: number))
        }
        channels = current
    }

    public func updateChannel(id: String, name: String, number: Int) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, number >= 1, number <= 9999 else { return }
        var current = channels
        guard let index = current.firstIndex(where: { $0.id == id }) else { return }
        current[index].name = trimmedName
        current[index].number = number
        channels = current
    }

    public func removeChannel(id: String) {
        var current = channels
        current.removeAll { $0.id == id }
        channels = current
    }

    public func findChannel(byName query: String) -> Int? {
        var trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        for suffix in [" cho tôi", " giúp tôi", " đi", " nhé", " for me", " please"] {
            if let range = trimmedQuery.range(of: suffix, options: [.caseInsensitive, .anchored, .backwards]) {
                trimmedQuery.removeSubrange(range)
            }
        }
        let normQuery = TvChannelStore.normalizeChannelName(trimmedQuery)

        for ch in channels {
            let normName = TvChannelStore.normalizeChannelName(ch.name)
            if normName == normQuery {
                return ch.number
            }
        }

        if let num = Int(trimmedQuery) {
            if let ch = channels.first(where: { $0.number == num }) {
                return ch.number
            }
            if num >= 1 && num <= 9999 {
                return num
            }
        }

        return nil
    }

    public static func normalizeChannelName(_ name: String) -> String {
        let lowercase = name.lowercased()
        let replaced = lowercase.replacingOccurrences(of: "đ", with: "d")
        let folded = replaced.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        let cleaned = folded.components(separatedBy: CharacterSet.punctuationCharacters).joined(separator: "")
        let components = cleaned.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return components.joined(separator: "")
    }
}
