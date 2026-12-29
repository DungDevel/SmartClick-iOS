import Foundation

public struct SavedTvDevice: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public var name: String
    public var ipAddress: String
    public var protocolType: String
    public var isActive: Bool

    public init(id: String = UUID().uuidString, name: String, ipAddress: String, protocolType: String, isActive: Bool = false) {
        self.id = id
        self.name = name
        self.ipAddress = ipAddress
        self.protocolType = protocolType
        self.isActive = isActive
    }
}
