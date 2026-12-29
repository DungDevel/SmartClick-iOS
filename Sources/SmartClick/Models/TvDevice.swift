import Foundation

public struct TvDevice: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let protocolType: String
    public var isConnected: Bool

    public static let mock = TvDevice(
        id: "samsung-01",
        name: "Samsung UE43DU7170",
        protocolType: "Samsung Tizen",
        isConnected: true
    )
}

public enum RemoteInputMode: String, CaseIterable, Identifiable, Sendable {
    case dpad = "D-Pad"
    case touchpad = "Touchpad"
    case numpad = "Numpad"

    public var id: String { rawValue }
}
