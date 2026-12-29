#if canImport(SwiftUI)
import Foundation
import Combine
import SmartClickCore

@MainActor
public class FakeTvController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .connected(deviceName: "Mock TV")
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil

    public init() {}

    public func connect(ipAddress: String) async {
        connectionState = .connected(deviceName: "Mock TV")
        feedbackMessage = "Connected to mock"
    }

    public func disconnect() async {
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
    }

    public func sendCommand(_ command: RemoteCommand) async {
        feedbackMessage = "Mock sent: \(command)"
    }
}
#endif
