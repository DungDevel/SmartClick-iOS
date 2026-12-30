import Foundation

public struct TvChannel: Codable, Identifiable, Equatable, Sendable {
    public let id: String
    public var name: String
    public var number: Int

    public init(id: String = UUID().uuidString, name: String, number: Int) {
        self.id = id
        self.name = name
        self.number = number
    }
}
