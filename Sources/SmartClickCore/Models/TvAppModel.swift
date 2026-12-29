import Foundation

public struct TvAppModel: Identifiable, Codable, Hashable, Sendable {
    public var id: String { appId }
    public let name: String
    public let appId: String
    public let protocolIds: [String: String]
    public let category: String
    public let symbol: String
    public let type: String

    enum CodingKeys: String, CodingKey {
        case name
        case appId = "id"
        case protocolIds = "protocol_ids"
        case category
        case symbol
        case type
    }
}
