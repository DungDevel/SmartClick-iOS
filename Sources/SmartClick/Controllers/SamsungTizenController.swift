#if canImport(SwiftUI)
import Foundation
import Combine
import Security
import SmartClickCore
import UIKit

@MainActor
public class SamsungTizenController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil
    @Published public var manualIpInput: String = "192.168.1.50"

    private var token: String? = nil
    private var expectedCertSha256: String? = nil
    private var webSocketTask: URLSessionWebSocketTask? = nil
    private var urlSession: URLSession? = nil
    private var currentIp: String = ""

    public init() {
        self.token = KeychainHelper.shared.read(key: "samsung_token")
        self.expectedCertSha256 = KeychainHelper.shared.read(key: "samsung_cert_sha256")

        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { _ in
            print("📺 [SamsungTV] App returned to foreground.")
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        connectionState = .connecting
        feedbackMessage = "Connecting to \(ipAddress)..."
        print("📺 [SamsungTV] Connecting to IP: \(ipAddress)")

        do {
            print("📺 [SamsungTV] Step 1: Fetching device info via http://\(ipAddress):8001/api/v2/")
            let deviceInfo = try await fetchDeviceInfo(ip: ipAddress)
            let deviceName = deviceInfo["modelName"] as? String ?? "Samsung TV"
            print("📺 [SamsungTV] Device info retrieved successfully. Model: \(deviceName)")

            print("📺 [SamsungTV] Step 2: Establishing WSS connection on port 8002 (Token saved: \(token != nil))")
            try await establishWebSocket(ip: ipAddress, deviceName: deviceName)
        } catch {
            print("📺 [SamsungTV] ❌ Connection error: \(error.localizedDescription)")
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Connection failed: \(error.localizedDescription)"
        }
    }

    public func disconnect() async {
        print("📺 [SamsungTV] Disconnecting user session...")
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard let key = SamsungKeyMapper.mapCommand(command) else {
            print("📺 [SamsungTV] ⚠️ Command not supported: \(command)")
            feedbackMessage = "Command not supported on Samsung TV"
            return
        }

        guard let jsonString = SamsungMessageBuilder.buildKeyCommand(key: key) else {
            return
        }

        let message = URLSessionWebSocketTask.Message.string(jsonString)
        do {
            try await webSocketTask?.send(message)
            print("📺 [SamsungTV] 📤 Sent command: \(command) (Key: \(key))")
            feedbackMessage = "Sent: \(command)"
        } catch {
            print("📺 [SamsungTV] ❌ Failed to send command: \(error.localizedDescription)")
            feedbackMessage = "Failed to send command"
        }
    }

    private func fetchDeviceInfo(ip: String) async throws -> [String: Any] {
        guard let url = URL(string: "http://\(ip):8001/api/v2/") else {
            throw URLError(.badURL)
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let device = json["device"] as? [String: Any] else {
            throw URLError(.cannotParseResponse)
        }
        return device
    }

    private func establishWebSocket(ip: String, deviceName: String) async throws {
        let appNameBase64 = Data("SmartClick".utf8).base64EncodedString()
        var urlString = "wss://\(ip):8002/api/v2/channels/samsung.remote.control?name=\(appNameBase64)"
        if let token = token {
            urlString += "&token=\(token)"
        }

        guard let url = URL(string: urlString) else {
            throw URLError(.badURL)
        }

        let delegate = SamsungWebSocketDelegate(expectedSha256: expectedCertSha256) { [weak self] certSha256 in
            Task { @MainActor in
                print("📺 [SamsungTV] 🔒 TOFU Certificate SHA-256 fingerprint captured: \(certSha256)")
                if self?.expectedCertSha256 == nil {
                    self?.expectedCertSha256 = certSha256
                    KeychainHelper.shared.save(key: "samsung_cert_sha256", value: certSha256)
                    print("📺 [SamsungTV] 💾 Saved certificate fingerprint to Keychain.")
                }
            }
        }

        let config = URLSessionConfiguration.default
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        self.urlSession = session

        connectionState = .waitingForApproval
        feedbackMessage = "Please press Allow on your Samsung TV..."
        print("📺 [SamsungTV] ⏳ Waiting for TV approval (Press Allow on TV)...")

        let task = session.webSocketTask(with: url)
        self.webSocketTask = task
        task.resume()

        listenForMessages(task: task, deviceName: deviceName)
    }

    private func listenForMessages(task: URLSessionWebSocketTask, deviceName: String) {
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self = self else { return }
                switch result {
                case .success(let message):
                    switch message {
                    case .string(let text):
                        self.handleWebSocketMessage(text, deviceName: deviceName)
                    default:
                        break
                    }
                    self.listenForMessages(task: task, deviceName: deviceName)
                case .failure(let error):
                    print("📺 [SamsungTV] ❌ WebSocket error received: \(error.localizedDescription)")
                    self.connectionState = .error(message: error.localizedDescription)
                    self.feedbackMessage = "Connection error"
                @unknown default:
                    break
                }
            }
        }
    }

    private func handleWebSocketMessage(_ text: String, deviceName: String) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let event = json["event"] as? String else {
            return
        }

        print("📺 [SamsungTV] 📥 Received WS Event: \(event)")

        if event == "ms.channel.connect" {
            if let dataMap = json["data"] as? [String: Any], let newToken = dataMap["token"] as? String {
                self.token = newToken
                KeychainHelper.shared.save(key: "samsung_token", value: newToken)
                print("📺 [SamsungTV] 💾 Saved new Samsung token to Keychain (token value omitted for security).")
            }
            connectionState = .connected(deviceName: deviceName)
            feedbackMessage = "Connected to \(deviceName)"
            print("📺 [SamsungTV] ✅ Successfully connected to \(deviceName)!")
        } else if event == "ms.channel.unauthorized" {
            print("📺 [SamsungTV] ⛔ Unauthorized / Rejected on TV.")
            connectionState = .error(message: "Rejected on TV")
            feedbackMessage = "Pairing rejected on TV"
        }
    }
}

private final class SamsungWebSocketDelegate: NSObject, URLSessionWebSocketDelegate, Sendable {
    private let expectedSha256: String?
    private let onCertCaptured: @Sendable (String) -> Void

    init(expectedSha256: String?, onCertCaptured: @escaping @Sendable (String) -> Void) {
        self.expectedSha256 = expectedSha256
        self.onCertCaptured = onCertCaptured
    }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust {

            if let certs = SecTrustCopyCertificateChain(trust) as? [SecCertificate], let cert = certs.first {
                let certData = SecCertificateCopyData(cert) as Data
                let sha256 = sha256Hex(certData)
                onCertCaptured(sha256)

                if let expected = expectedSha256 {
                    if sha256.lowercased() == expected.lowercased() {
                        print("📺 [SamsungTV] 🔐 Certificate pinning verification passed.")
                        return (.useCredential, URLCredential(trust: trust))
                    } else {
                        print("📺 [SamsungTV] ❌ Certificate pinning failed! Expected: \(expected), Got: \(sha256)")
                        return (.cancelAuthenticationChallenge, nil)
                    }
                } else {
                    print("📺 [SamsungTV] 🔓 TOFU: Accepting self-signed certificate on first use.")
                    return (.useCredential, URLCredential(trust: trust))
                }
            }
        }
        return (.performDefaultHandling, nil)
    }

    private func sha256Hex(_ data: Data) -> String {
        var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        data.withUnsafeBytes {
            _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &hash)
        }
        return hash.map { String(format: "%02x", $0) }.joined()
    }
}
import CommonCrypto
#endif
