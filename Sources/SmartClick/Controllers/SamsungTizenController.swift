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
    @Published public var manualIpInput: String = ""

    private var token: String? = nil
    private var expectedCertSha256: String? = nil
    private var webSocketTask: URLSessionWebSocketTask? = nil
    private var urlSession: URLSession? = nil
    private var currentIp: String = ""
    private var isConnectedOnce: Bool = false
    private var isRetrying: Bool = false
    private var connectionSessionId: UUID = UUID()
    private var retryTask: Task<Void, Never>? = nil
    private var connectionAttempt: ConnectionAttempt? = nil

    public init() {
        self.token = KeychainHelper.shared.read(key: "samsung_token")
        self.expectedCertSha256 = KeychainHelper.shared.read(key: "samsung_cert_sha256")

        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                ConnectionLogStore.shared.addLog("SamsungTV: App returned to foreground. Checking connection state...")
                let shouldReconnect: Bool = {
                    switch self.connectionState {
                    case .disconnected, .error: return true
                    default: return false
                    }
                }()
                if shouldReconnect, !self.currentIp.isEmpty, self.isConnectedOnce {
                    ConnectionLogStore.shared.addLog("SamsungTV: Reconnecting to active IP \(self.currentIp)...")
                    await self.connect(ipAddress: self.currentIp)
                }
            }
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        let sessionId = UUID()
        self.connectionSessionId = sessionId
        retryTask?.cancel()
        retryTask = nil
        connectionAttempt?.cancel()
        connectionAttempt = nil

        connectionState = .connecting
        feedbackMessage = "Connecting to \(ipAddress)..."
        ConnectionLogStore.shared.addLog("SamsungTV: Connecting to IP \(ipAddress)")

        do {
            ConnectionLogStore.shared.addLog("SamsungTV: Fetching device info from http://\(ipAddress):8001/api/v2/")
            let deviceName = try await fetchDeviceModelName(ip: ipAddress)
            guard self.connectionSessionId == sessionId else { return }
            ConnectionLogStore.shared.addLog("SamsungTV: Device info retrieved: \(deviceName)")

            ConnectionLogStore.shared.addLog("SamsungTV: Establishing WSS connection on port 8002")
            try await establishWebSocket(ip: ipAddress, deviceName: deviceName, sessionId: sessionId)
        } catch {
            guard self.connectionSessionId == sessionId else { return }
            ConnectionLogStore.shared.addLog("SamsungTV: Connection failed: \(error.localizedDescription)")
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Connection failed: \(error.localizedDescription)"
        }
    }

    public func disconnect() async {
        ConnectionLogStore.shared.addLog("SamsungTV: Disconnecting user session...")
        connectionSessionId = UUID()
        connectionAttempt?.cancel()
        connectionAttempt = nil
        retryTask?.cancel()
        retryTask = nil
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
        isConnectedOnce = false
        isRetrying = false
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard case .connected = connectionState else {
            feedbackMessage = "Chưa kết nối TV"
            ConnectionLogStore.shared.addLog("SamsungTV: Command ignored, not connected.")
            return
        }

        switch command {
        case .text(let str):
            await sendText(str)
            return
        case .backspace:
            await sendRawKey("KEY_BACKSPACE")
            return
        case .enter:
            await sendRawKey("KEY_ENTER")
            return
        default:
            break
        }

        guard let key = SamsungKeyMapper.mapCommand(command) else {
            ConnectionLogStore.shared.addLog("SamsungTV: Command not supported: \(command)")
            feedbackMessage = "Command not supported on Samsung TV"
            return
        }
        await sendRawKey(key)
    }

    private func sendRawKey(_ key: String) async {
        guard let jsonString = SamsungMessageBuilder.buildKeyCommand(key: key) else {
            return
        }

        let message = URLSessionWebSocketTask.Message.string(jsonString)
        do {
            try await webSocketTask?.send(message)
            ConnectionLogStore.shared.addLog("SamsungTV: Sent key \(key)")
            feedbackMessage = "Sent: \(key)"
        } catch {
            ConnectionLogStore.shared.addLog("SamsungTV: Failed to send command, connection lost.")
            feedbackMessage = "Failed to send command"
            handleConnectionLoss()
        }
    }

    private func sendText(_ text: String) async {
        guard let msg1 = SamsungMessageBuilder.buildTextEmitMessage(),
              let msg2 = SamsungMessageBuilder.buildTextStringMessage(text: text),
              let msg3 = SamsungMessageBuilder.buildTextEndMessage() else {
            return
        }
        let messages = [msg1, msg2, msg3]
        for jsonString in messages {
            let message = URLSessionWebSocketTask.Message.string(jsonString)
            do {
                try await webSocketTask?.send(message)
                try? await Task.sleep(nanoseconds: 100_000_000)
            } catch {
                ConnectionLogStore.shared.addLog("SamsungTV: Failed to send text input, connection lost.")
                feedbackMessage = "Failed to send text input"
                handleConnectionLoss()
                return
            }
        }
        ConnectionLogStore.shared.addLog("SamsungTV: Sent text input")
        feedbackMessage = "Sent text input"
    }

    public func launchApp(appId: String) async -> Bool {
        guard case .connected = connectionState, !currentIp.isEmpty else { return false }
        guard let url = URL(string: "http://\(currentIp):8001/api/v2/applications/\(appId)") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                ConnectionLogStore.shared.addLog("SamsungTV: Launch app ID \(appId) HTTP status \(httpResponse.statusCode)")
                return (200...299).contains(httpResponse.statusCode)
            }
        } catch {
            ConnectionLogStore.shared.addLog("SamsungTV: Launch app error: \(error.localizedDescription)")
        }
        return false
    }

    private func handleConnectionLoss() {
        guard isConnectedOnce, !currentIp.isEmpty, !isRetrying else { return }
        isRetrying = true
        let ip = currentIp
        let sessionId = connectionSessionId
        ConnectionLogStore.shared.addLog("SamsungTV: Connection dropped unexpectedly. Attempting auto-reconnect (max 5 attempts)...")
        retryTask = Task { @MainActor in
            do {
                try await RetryManager.retryOperation(maxAttempts: 5, delay: 2.0) {
                    try Task.checkCancellation()
                    let isValid = await MainActor.run {
                        self.connectionSessionId == sessionId && self.isConnectedOnce
                    }
                    guard isValid else { throw URLError(.cancelled) }
                    let name = try await self.fetchDeviceModelName(ip: ip)
                    try await self.establishWebSocket(ip: ip, deviceName: name, sessionId: sessionId)
                }
            } catch {
                guard self.connectionSessionId == sessionId else { return }
                ConnectionLogStore.shared.addLog("SamsungTV: Auto-reconnect failed after 5 attempts: \(error.localizedDescription)")
                self.connectionState = .error(message: "Connection failed after 5 attempts")
                self.feedbackMessage = "Connection failed"
            }
            self.isRetrying = false
        }
    }

    private func fetchDeviceModelName(ip: String) async throws -> String {
        guard let url = URL(string: "http://\(ip):8001/api/v2/") else {
            throw URLError(.badURL)
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let device = json["device"] as? [String: Any],
              let model = device["modelName"] as? String else {
            return "Samsung TV"
        }
        return model
    }

    private func establishWebSocket(ip: String, deviceName: String, sessionId: UUID) async throws {
        let appNameBase64 = Data("SmartClick".utf8).base64EncodedString()
        var actualUrlString = "wss://\(ip):8002/api/v2/channels/samsung.remote.control?name=\(appNameBase64)"
        if let token = token {
            actualUrlString += "&token=\(token)"
        }

        guard let url = URL(string: actualUrlString) else {
            throw URLError(.badURL)
        }

        let delegate = SamsungWebSocketDelegate(expectedSha256: expectedCertSha256) { [weak self] certSha256 in
            Task { @MainActor in
                ConnectionLogStore.shared.addLog("SamsungTV: TOFU Certificate fingerprint captured")
                if self?.expectedCertSha256 == nil {
                    self?.expectedCertSha256 = certSha256
                    KeychainHelper.shared.save(key: "samsung_cert_sha256", value: certSha256)
                    ConnectionLogStore.shared.addLog("SamsungTV: Saved certificate fingerprint to Keychain")
                }
            }
        }

        let config = URLSessionConfiguration.default
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        self.urlSession = session

        connectionState = .waitingForApproval
        feedbackMessage = "Please press Allow on your Samsung TV..."
        ConnectionLogStore.shared.addLog("SamsungTV: Waiting for TV approval...")

        try await withCheckedThrowingContinuation { continuation in
            let attempt = ConnectionAttempt(continuation: continuation, timeout: 30.0) { [weak self] in
                Task { @MainActor in
                    guard let self = self, self.connectionSessionId == sessionId else { return }
                    self.webSocketTask?.cancel(with: .normalClosure, reason: nil)
                }
            }
            self.connectionAttempt = attempt

            let task = session.webSocketTask(with: url)
            self.webSocketTask = task
            task.resume()

            listenForMessages(task: task, deviceName: deviceName, sessionId: sessionId)
        }
    }

    private func listenForMessages(task: URLSessionWebSocketTask, deviceName: String, sessionId: UUID) {
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self = self, self.connectionSessionId == sessionId else { return }
                switch result {
                case .success(let message):
                    switch message {
                    case .string(let text):
                        self.handleWebSocketMessage(text, deviceName: deviceName, sessionId: sessionId)
                    default:
                        break
                    }
                    self.listenForMessages(task: task, deviceName: deviceName, sessionId: sessionId)
                case .failure(let error):
                    ConnectionLogStore.shared.addLog("SamsungTV: WebSocket error: \(error.localizedDescription)")
                    self.connectionAttempt?.finish(throwing: error)
                    self.connectionState = .error(message: error.localizedDescription)
                    self.feedbackMessage = "Connection error"
                    self.handleConnectionLoss()
                @unknown default:
                    break
                }
            }
        }
    }

    private func handleWebSocketMessage(_ text: String, deviceName: String, sessionId: UUID) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let event = json["event"] as? String else {
            return
        }

        ConnectionLogStore.shared.addLog("SamsungTV: WS Event: \(event)")

        if event == "ms.channel.connect" {
            if let dataMap = json["data"] as? [String: Any], let newToken = dataMap["token"] as? String {
                self.token = newToken
                KeychainHelper.shared.save(key: "samsung_token", value: newToken)
                ConnectionLogStore.shared.addLog("SamsungTV: Saved new token to Keychain")
            }
            connectionState = .connected(deviceName: deviceName)
            feedbackMessage = "Connected to \(deviceName)"
            isConnectedOnce = true
            isRetrying = false
            ConnectionLogStore.shared.addLog("SamsungTV: Connected successfully to \(deviceName)")

            connectionAttempt?.finish()
            connectionAttempt = nil
        } else if event == "ms.channel.unauthorized" {
            ConnectionLogStore.shared.addLog("SamsungTV: Unauthorized / Rejected on TV")
            connectionState = .error(message: "Rejected on TV")
            feedbackMessage = "Pairing rejected on TV"

            connectionAttempt?.finish(throwing: NSError(domain: "SamsungTV", code: 401, userInfo: [NSLocalizedDescriptionKey: "Rejected on TV"]))
            connectionAttempt = nil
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
                        return (.useCredential, URLCredential(trust: trust))
                    } else {
                        return (.cancelAuthenticationChallenge, nil)
                    }
                } else {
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
