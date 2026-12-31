#if canImport(SwiftUI)
import Foundation
import Combine
import SmartClickCore
import Security
import CryptoKit

@MainActor
public class VizioController: NSObject, ObservableObject, ITvController, URLSessionDelegate {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil

    private var currentIp: String = ""
    private var activePort: Int = 7345
    private var authToken: String? = nil
    private lazy var urlSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10.0
        config.timeoutIntervalForResource = 10.0
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    public override init() {
        super.init()
    }

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            connectionState = .error(message: "Not a local network IP")
            feedbackMessage = "Invalid local IP address"
            return
        }

        self.authToken = KeychainHelper.shared.read(key: "vizio_auth_token_\(ipAddress)") ?? KeychainHelper.shared.read(key: "vizio_auth_token")

        connectionState = .connecting
        feedbackMessage = "Connecting to Vizio TV at \(ipAddress)..."

        let ports = [7345, 9000]
        var connected = false

        for port in ports {
            if await testConnection(ip: ipAddress, port: port) {
                self.activePort = port
                connected = true
                break
            }
        }

        if connected {
            connectionState = .connected(deviceName: "Vizio SmartCast TV")
            feedbackMessage = "Connected to Vizio TV"
        } else {
            connectionState = .error(message: "Connection failed")
            feedbackMessage = "Failed to connect to Vizio TV"
        }
    }

    private func testConnection(ip: String, port: Int) async -> Bool {
        guard let url = URL(string: "https://\(ip):\(port)/state/device/power_mode") else { return false }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5.0
        if let token = authToken {
            request.setValue(token, forHTTPHeaderField: "AUTH")
        }
        do {
            let (_, response) = try await urlSession.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                    connectionState = .error(message: "401/403 Unauthorized")
                    feedbackMessage = "Authentication failed (401/403)"
                    return false
                }
                return (200...299).contains(httpResponse.statusCode)
            }
        } catch {
            return false
        }
        return false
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
            feedbackMessage = "Text input not supported on Vizio TV"
            return
        default:
            break
        }

        guard let key = VizioKeyMapper.mapCommand(command) else {
            feedbackMessage = "Command not supported on Vizio TV"
            return
        }

        await sendKey(codeset: key.codeset, code: key.code)
    }

    public func launchApp(appId: String) async -> Bool {
        guard let url = URL(string: "https://\(currentIp):\(activePort)/app/launch"),
              let bodyData = VizioAppCatalog.launchAppBody(forAppId: appId) else {
            return false
        }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 10.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = authToken {
            request.setValue(token, forHTTPHeaderField: "AUTH")
        }
        request.httpBody = bodyData

        do {
            let (data, response) = try await urlSession.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) {
                return VizioMessageBuilder.parseResponseStatus(data)
            }
        } catch {
            return false
        }
        return false
    }

    private func sendKey(codeset: Int, code: Int) async {
        guard let url = URL(string: "https://\(currentIp):\(activePort)/key_command/") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 10.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = authToken {
            request.setValue(token, forHTTPHeaderField: "AUTH")
        }
        request.httpBody = VizioMessageBuilder.keyCommandBody(codeset: codeset, code: code)

        do {
            let (data, response) = try await urlSession.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                    connectionState = .error(message: "401/403 Unauthorized")
                    feedbackMessage = "Authentication failed (401/403)"
                    return
                }
                guard (200...299).contains(httpResponse.statusCode), VizioMessageBuilder.parseResponseStatus(data) else {
                    feedbackMessage = "Failed to send command"
                    return
                }
                feedbackMessage = "Sent key command"
            }
        } catch {
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Network error: \(error.localizedDescription)"
        }
    }

    public nonisolated func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust {
            let host = challenge.protectionSpace.host
            if RokuUrlBuilder.isLocalIp(host) {
                if let cert = SecTrustGetCertificateAtIndex(trust, 0) {
                    let certData = SecCertificateCopyData(cert) as Data
                    let digest = SHA256.hash(data: certData)
                    let hexHash = Data(digest).map { String(format: "%02x", $0) }.joined()
                    let storedKey = "vizio_cert_sha256_\(host)"
                    if let savedHash = UserDefaults.standard.string(forKey: storedKey) {
                        if savedHash == hexHash {
                            completionHandler(.useCredential, URLCredential(trust: trust))
                            return
                        } else {
                            completionHandler(.cancelAuthenticationChallenge, nil)
                            return
                        }
                    } else {
                        UserDefaults.standard.set(hexHash, forKey: storedKey)
                        completionHandler(.useCredential, URLCredential(trust: trust))
                        return
                    }
                }
            }
        }
        completionHandler(.cancelAuthenticationChallenge, nil)
    }
}
#endif
