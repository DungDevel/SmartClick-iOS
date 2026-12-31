#if canImport(SwiftUI)
import Foundation
import Combine
import SmartClickCore

@MainActor
public class SonyController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil
    @Published public var installedApps: [TvAppModel] = []
    @Published public var appListError: String? = nil
    private var tvApps: [SonyAppInfo] = []

    private var currentIp: String = ""
    private var psk: String = ""

    public init() {}

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            connectionState = .error(message: "Not a local network IP")
            feedbackMessage = "Invalid local IP address"
            return
        }

        let key = KeychainHelper.shared.read(key: "sony_psk_\(ipAddress)") ?? KeychainHelper.shared.read(key: "sony_psk") ?? ""
        self.psk = key

        connectionState = .connecting
        feedbackMessage = "Connecting to Sony TV at \(ipAddress)..."

        guard let url = URL(string: "http://\(ipAddress)/sony/system") else {
            connectionState = .error(message: "Invalid URL")
            feedbackMessage = "Invalid URL"
            return
        }

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.timeoutInterval = 5.0
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            if !psk.isEmpty {
                request.setValue(psk, forHTTPHeaderField: "X-Auth-PSK")
            }
            let bodyDict: [String: Any] = [
                "method": "getSystemInformation",
                "params": [],
                "id": 1,
                "version": "1.0"
            ]
            request.httpBody = try? JSONSerialization.data(withJSONObject: bodyDict)

            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 403 || httpResponse.statusCode == 401 {
                    connectionState = .error(message: "Wrong PSK")
                    feedbackMessage = "Wrong Pre-Shared Key (403/401)"
                    return
                }
                guard (200...299).contains(httpResponse.statusCode) else {
                    connectionState = .error(message: "HTTP status \(httpResponse.statusCode)")
                    feedbackMessage = "Connection failed with status \(httpResponse.statusCode)"
                    return
                }
            }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let _ = json["error"] {
                connectionState = .error(message: "Wrong PSK / Auth error")
                feedbackMessage = "Wrong Pre-Shared Key"
                return
            }

            connectionState = .connected(deviceName: "Sony Bravia TV")
            feedbackMessage = "Connected to Sony Bravia TV"
        } catch {
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Connection failed: \(error.localizedDescription)"
        }
    }

    public func disconnect() async {
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard case .connected = connectionState else {
            feedbackMessage = "TV is not connected"
            return
        }

        switch command {
        case .text:
            feedbackMessage = "Text input not supported on Sony TV"
            return
        default:
            break
        }

        guard let key = SonyKeyMapper.mapCommand(command) else {
            feedbackMessage = "Command not supported on Sony TV"
            return
        }

        await sendKey(key)
    }

    public func appUri(for app: TvAppModel) -> String? {
        SonyAppMessageBuilder.matchApp(apps: tvApps, targetName: app.name)?.uri
    }

    public func fetchApps() async {
        appListError = nil; installedApps = []; tvApps = []
        guard let url = URL(string: "http://\(currentIp)/sony/appControl") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !psk.isEmpty {
            request.setValue(psk, forHTTPHeaderField: "X-Auth-PSK")
        }
        request.httpBody = SonyAppMessageBuilder.buildGetApplicationListRequest().data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode),
               let jsonString = String(data: data, encoding: .utf8) {
                let rawApps = SonyAppMessageBuilder.parseApplicationList(jsonString: jsonString)
                self.tvApps = rawApps
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any], json["error"] != nil {
                    self.appListError = "Sony API error"
                }
                let allCatalogApps = ChannelCatalog.loadChannels()
                let matched = allCatalogApps.filter { catalogApp in
                    SonyAppMessageBuilder.matchApp(apps: rawApps, targetName: catalogApp.name) != nil ||
                    (catalogApp.protocolIds["sony"] != nil && rawApps.contains(where: { $0.uri.contains(catalogApp.protocolIds["sony"]!) }))
                }
                self.installedApps = matched
            } else {
                self.installedApps = []; self.appListError = "Sony appControl request failed"
            }
        } catch {
            self.installedApps = []; self.appListError = "Sony appControl request failed"
        }
    }

    public func launchApp(uri: String) async -> Bool {
        guard let url = URL(string: "http://\(currentIp)/sony/appControl"),
              let jsonString = SonyAppMessageBuilder.buildSetActiveAppRequest(uri: uri) else {
            return false
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !psk.isEmpty {
            request.setValue(psk, forHTTPHeaderField: "X-Auth-PSK")
        }
        request.httpBody = jsonString.data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                return false
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let _ = json["error"] {
                return false
            }
            return true
        } catch {
            return false
        }
    }

    private func sendKey(_ key: String) async {
        guard let url = URL(string: "http://\(currentIp)/sony/ircc") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 3.0
        request.setValue("urn:schemas-sony-com:service:IRCC:1#X_SendIRCC", forHTTPHeaderField: "SOAPACTION")
        request.setValue("text/xml; charset=utf-8", forHTTPHeaderField: "Content-Type")
        if !psk.isEmpty {
            request.setValue(psk, forHTTPHeaderField: "X-Auth-PSK")
        }

        let xmlBody = """
        <?xml version="1.0"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
          <s:Body>
            <u:X_SendIRCC xmlns:u="urn:schemas-sony-com:service:IRCC:1">
              <IRCCCode>\(key)</IRCCCode>
            </u:X_SendIRCC>
          </s:Body>
        </s:Envelope>
        """
        request.httpBody = xmlBody.data(using: .utf8)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if (200...299).contains(code) {
                feedbackMessage = "Sent: \(key)"
            } else {
                feedbackMessage = "Failed to send command"
                if code == 401 || code == 403 {
                    connectionState = .error(message: "Wrong PSK")
                }
            }
        } catch {
            feedbackMessage = "Failed to send command"
            connectionState = .error(message: error.localizedDescription)
        }
    }
}
#endif
