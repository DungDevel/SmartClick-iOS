import Foundation

public struct TvAppModel: Identifiable, Codable, Hashable, Sendable {
    public var id: String { appId }
    public let name: String
    public let appId: String
    public let protocolIds: [String: String]
    public let keywords: [String]
    public let category: String
    public let symbol: String
    public let type: String

    enum CodingKeys: String, CodingKey {
        case name
        case appId = "id"
        case protocolIds = "protocol_ids"
        case keywords
        case category
        case symbol
        case type
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        appId = try container.decode(String.self, forKey: .appId)
        protocolIds = try container.decode([String: String].self, forKey: .protocolIds)
        keywords = try container.decodeIfPresent([String].self, forKey: .keywords) ?? []
        category = try container.decode(String.self, forKey: .category)
        symbol = try container.decode(String.self, forKey: .symbol)
        type = try container.decode(String.self, forKey: .type)
    }
}
