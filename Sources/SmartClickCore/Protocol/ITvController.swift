import Foundation

public enum TvConnectionState: Equatable, Sendable {
    case disconnected
    case connecting
    case waitingForApproval
    case connected(deviceName: String)
    case error(message: String)
}

public enum RemoteInputMode: String, CaseIterable, Identifiable, Sendable {
    case dpad = "D-Pad"
    case touchpad = "Touchpad"
    case numpad = "Numpad"

    public var id: String { rawValue }
}

#if canImport(Combine)
import Combine
@MainActor
public protocol ITvController: ObservableObject, Sendable {
    var connectionState: TvConnectionState { get }
    var inputMode: RemoteInputMode { get set }
    var volume: Int { get }
    var isMuted: Bool { get }
    var powerState: Bool { get }
    var feedbackMessage: String? { get }

    func sendCommand(_ command: RemoteCommand) async
    func connect(ipAddress: String) async
    func disconnect() async
}
#else
public protocol ITvController: Sendable {
    var connectionState: TvConnectionState { get }
    var inputMode: RemoteInputMode { get set }
    var volume: Int { get }
    var isMuted: Bool { get }
    var powerState: Bool { get }
    var feedbackMessage: String? { get }

    func sendCommand(_ command: RemoteCommand) async
    func connect(ipAddress: String) async
    func disconnect() async
}
#endif
