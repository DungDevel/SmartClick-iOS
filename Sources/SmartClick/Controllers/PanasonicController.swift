#if canImport(SwiftUI)
import Foundation
import Combine
import SmartClickCore

@MainActor
public class PanasonicController: ObservableObject, ITvController {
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
        feedbackMessage = "Connecting to Panasonic TV at \(ipAddress)..."
        ConnectionLogStore.shared.addLog("PanasonicTV: Connecting to IP \(ipAddress)")

        guard let url = URL(string: "http://\(ipAddress):55000/nrc/sdd_0.xml") else {
            connectionState = .error(message: "Invalid URL")
            feedbackMessage = "Invalid URL"
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 5.0

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard statusCode == 200, let xmlString = String(data: data, encoding: .utf8) else {
                connectionState = .error(message: "Connection failed")
                feedbackMessage = "Connection failed"
                ConnectionLogStore.shared.addLog("PanasonicTV: Failed to fetch sdd_0.xml, status \(statusCode)")
                return
            }

            let tvType = PanasonicDiscovery.parseSddXml(xmlString)
            switch tvType {
            case .unencrypted:
                connectionState = .connected(deviceName: "Panasonic Viera TV")
                feedbackMessage = "Connected to Panasonic Viera TV"
                ConnectionLogStore.shared.addLog("PanasonicTV: Successfully connected (unencrypted)")
            case .encrypted:
                connectionState = .error(message: "Encrypted Panasonic TV not supported")
                feedbackMessage = "Encrypted Panasonic TV not supported"
                ConnectionLogStore.shared.addLog("PanasonicTV: Connected to encrypted Panasonic TV (not supported)")
            case .notPanasonic:
                connectionState = .error(message: "Not a Panasonic TV")
                feedbackMessage = "Not a Panasonic TV"
                ConnectionLogStore.shared.addLog("PanasonicTV: Invalid SDD response, not Panasonic")
            }
        } catch {
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Connection failed: \(error.localizedDescription)"
            ConnectionLogStore.shared.addLog("PanasonicTV: Connect error - \(error.localizedDescription)")
        }
    }

    public func disconnect() async {
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
        ConnectionLogStore.shared.addLog("PanasonicTV: Disconnected")
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard case .connected = connectionState else {
            feedbackMessage = "TV is not connected"
            ConnectionLogStore.shared.addLog("PanasonicTV: Command ignored, not connected.")
            return
        }

        guard let keyEvent = PanasonicKeyMapper.mapCommand(command) else {
            feedbackMessage = "Command not supported on Panasonic TV"
            ConnectionLogStore.shared.addLog("PanasonicTV: Unsupported command \(command)")
            return
        }

        let soap = PanasonicMessageBuilder.sendKeySoap(keyEvent: keyEvent)
        await sendSoap(soap: soap)
    }

    public func launchApp(appId: String) async -> Bool {
        guard case .connected = connectionState else {
            feedbackMessage = "TV is not connected"
            return false
        }

        guard let productId = PanasonicAppCatalog.mapAppId(appId) else {
            feedbackMessage = "App not supported on Panasonic TV"
            return false
        }

        let soap = PanasonicMessageBuilder.launchAppSoap(appId: productId)
        return await sendSoapBool(soap: soap)
    }

    private func sendSoap(soap: (soapAction: String, body: String)) async {
        let success = await sendSoapBool(soap: soap)
        if success {
            feedbackMessage = "Sent command"
            ConnectionLogStore.shared.addLog("PanasonicTV: Sent soap command successfully")
        } else {
            feedbackMessage = "Failed to send command"
            ConnectionLogStore.shared.addLog("PanasonicTV: Failed to send soap command")
        }
    }

    private func sendSoapBool(soap: (soapAction: String, body: String)) async -> Bool {
        guard let url = PanasonicMessageBuilder.controlUrl(ip: currentIp) else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue(soap.soapAction, forHTTPHeaderField: "SOAPAction")
        request.httpBody = soap.body.data(using: .utf8)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            return (200...299).contains(statusCode)
        } catch {
            ConnectionLogStore.shared.addLog("PanasonicTV: SOAP request error - \(error.localizedDescription)")
            return false
        }
    }
}
#endif
