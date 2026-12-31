#if canImport(SwiftUI)
import Foundation
import Combine
import SmartClickCore

@MainActor
public class PhilipsController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil

    private var currentIp: String = ""

    public init() {}

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            connectionState = .error(message: "Not a local network IP")
            feedbackMessage = "Invalid local IP address"
            return
        }

        connectionState = .connecting
        feedbackMessage = "Connecting to Philips TV at \(ipAddress)..."
        ConnectionLogStore.shared.addLog("PhilipsTV: Connecting to IP \(ipAddress)")

        guard let url = PhilipsMessageBuilder.systemUrl(ip: ipAddress) else {
            connectionState = .error(message: "Invalid URL")
            feedbackMessage = "Invalid URL"
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 5.0

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard statusCode == 200, let info = PhilipsDiscovery.parseSystemResponse(data) else {
                connectionState = .error(message: "Connection failed")
                feedbackMessage = "Connection failed"
                ConnectionLogStore.shared.addLog("PhilipsTV: Failed to parse system response, status \(statusCode)")
                return
            }

            connectionState = .connected(deviceName: info.name)
            feedbackMessage = "Connected to \(info.name)"
            ConnectionLogStore.shared.addLog("PhilipsTV: Successfully connected to \(info.name) (\(info.model))")
        } catch {
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Connection failed: \(error.localizedDescription)"
            ConnectionLogStore.shared.addLog("PhilipsTV: Connect error - \(error.localizedDescription)")
        }
    }

    public func disconnect() async {
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
        ConnectionLogStore.shared.addLog("PhilipsTV: Disconnected")
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard case .connected = connectionState else {
            feedbackMessage = "TV is not connected"
            ConnectionLogStore.shared.addLog("PhilipsTV: Command ignored, not connected.")
            return
        }

        guard let key = PhilipsKeyMapper.mapCommand(command) else {
            feedbackMessage = "Command not supported on Philips TV"
            ConnectionLogStore.shared.addLog("PhilipsTV: Unsupported command \(command)")
            return
        }

        guard let url = PhilipsMessageBuilder.inputKeyUrl(ip: currentIp),
              let bodyData = PhilipsMessageBuilder.inputKeyBody(key: key) else {
            feedbackMessage = "Failed to send command"
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = bodyData

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            if (200...299).contains(statusCode) {
                feedbackMessage = "Sent: \(key)"
                ConnectionLogStore.shared.addLog("PhilipsTV: Sent key \(key) successfully")
            } else {
                feedbackMessage = "Failed to send command"
                ConnectionLogStore.shared.addLog("PhilipsTV: Failed to send key \(key), status \(statusCode)")
            }
        } catch {
            feedbackMessage = "Failed to send command"
            ConnectionLogStore.shared.addLog("PhilipsTV: Send key error - \(error.localizedDescription)")
        }
    }
}
#endif
