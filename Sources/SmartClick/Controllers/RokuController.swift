#if canImport(SwiftUI)
import Foundation
import Combine
import SmartClickCore

@MainActor
public class RokuController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil
    @Published public var installedApps: [RokuInstalledApp] = []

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
        feedbackMessage = "Connecting to Roku TV at \(ipAddress)..."

        guard let url = RokuUrlBuilder.deviceInfoUrl(ip: ipAddress) else {
            connectionState = .error(message: "Invalid URL")
            feedbackMessage = "Invalid URL"
            return
        }

        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 5.0
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 403 {
                    connectionState = .error(message: "403 Forbidden")
                    feedbackMessage = "Settings > System > Advanced system settings > Control by mobile apps > Enabled"
                    return
                }
                guard (200...299).contains(httpResponse.statusCode) else {
                    connectionState = .error(message: "HTTP status \(httpResponse.statusCode)")
                    feedbackMessage = "Connection failed with status \(httpResponse.statusCode)"
                    return
                }
            }

            let xmlString = String(data: data, encoding: .utf8) ?? ""
            let devName = RokuXmlParser.parseDeviceInfoName(xmlString) ?? "Roku TV"
            connectionState = .connected(deviceName: devName)
            feedbackMessage = "Connected to \(devName)"
            await fetchInstalledApps()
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
        case .text(let str):
            for char in str {
                feedbackMessage = "Sent text"
                ConnectionLogStore.shared.addLog("RokuTV: Sent text input")
                let safe = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
                let encoded = String(char).addingPercentEncoding(withAllowedCharacters: safe) ?? ""
                let success = await sendKeyBool("Lit_\(encoded)")
                if !success {
                    return
                }
            }
            return
        default:
            break
        }

        guard let key = RokuKeyMapper.mapCommand(command) else {
            feedbackMessage = "Command not supported on Roku TV"
            return
        }

        await sendKey(key)
    }

    private func sendKey(_ key: String) async {
        guard let url = RokuUrlBuilder.keypressUrl(ip: currentIp, key: key) else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 3.0

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                feedbackMessage = "Sent: \(key)"
            } else if (response as? HTTPURLResponse)?.statusCode == 403 {
                feedbackMessage = "Settings > System > Advanced system settings > Control by mobile apps > Enabled"
            } else {
                feedbackMessage = "Failed to send command"
            }
        } catch {
            feedbackMessage = "Failed to send command"
        }
    }

    private func sendKeyBool(_ key: String) async -> Bool {
        guard let url = RokuUrlBuilder.keypressUrl(ip: currentIp, key: key) else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 3.0

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 403 {
                    feedbackMessage = "Settings > System > Advanced system settings > Control by mobile apps > Enabled"
                    return false
                }
                if (200...299).contains(httpResponse.statusCode) {
                    return true
                }
            }
        } catch {
            feedbackMessage = "Failed to send command"
        }
        feedbackMessage = "Failed to send command"
        return false
    }

    public func fetchInstalledApps() async {
        guard let url = RokuUrlBuilder.appsUrl(ip: currentIp) else { return }
        try? await Task.sleep(nanoseconds: 100_000_000)
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                let xml = String(data: data, encoding: .utf8) ?? ""
                self.installedApps = RokuXmlParser.parseApps(xml)
            }
        } catch {
            // ignore
        }
    }

    public func launchApp(appId: String) async -> Bool {
        guard case .connected = connectionState else { return false }
        guard let url = RokuUrlBuilder.launchUrl(ip: currentIp, appId: appId) else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                feedbackMessage = "Launched app"
                return true
            }
        } catch {
            // ignore
        }
        return false
    }
}
#endif
