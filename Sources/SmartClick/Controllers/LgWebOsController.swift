#if canImport(SwiftUI)
import Foundation
import Combine
import Security
import SmartClickCore
import UIKit
import CommonCrypto

@MainActor
public class LgWebOsController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil
    @Published public var manualIpInput: String = ""
    @Published public var installedApps: [LgInstalledApp] = []

    private var clientKey: String? = nil
    private var expectedCertSha256: String? = nil
    private var webSocketTask: URLSessionWebSocketTask? = nil
    private var pointerSocketTask: URLSessionWebSocketTask? = nil
    private var urlSession: URLSession? = nil
    private var commandIdCounter = 1
    private var currentIp: String = ""
    private var isConnectedOnce: Bool = false
    private var isRetrying: Bool = false
    private var connectionSessionId: UUID = UUID()
    private var retryTask: Task<Void, Never>? = nil
    private var connectionAttempt: ConnectionAttempt? = nil
    private var pendingLaunchContinuations: [String: CheckedContinuation<Bool, Never>] = [:]

    public init() {
        self.clientKey = KeychainHelper.shared.read(key: "lg_client_key")
        self.expectedCertSha256 = KeychainHelper.shared.read(key: "lg_cert_sha256")

        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self = self else { return }
                ConnectionLogStore.shared.addLog("LGTV: App returned to foreground. Checking connection state...")
                let shouldReconnect: Bool = {
                    switch self.connectionState {
                    case .disconnected, .error: return true
                    default: return false
                    }
                }()
                if shouldReconnect, !self.currentIp.isEmpty, self.isConnectedOnce {
                    ConnectionLogStore.shared.addLog("LGTV: Reconnecting to active IP \(self.currentIp)...")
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
        feedbackMessage = "Connecting to LG TV at \(ipAddress)..."
        ConnectionLogStore.shared.addLog("LGTV: Connecting to IP \(ipAddress)")

        do {
            try await performConnection(ipAddress: ipAddress, sessionId: sessionId)
        } catch {
            guard self.connectionSessionId == sessionId else { return }
            ConnectionLogStore.shared.addLog("LGTV: Connection failed: \(error.localizedDescription)")
            connectionState = .error(message: error.localizedDescription)
            feedbackMessage = "Connection failed: \(error.localizedDescription)"
        }
    }

    private func performConnection(ipAddress: String, sessionId: UUID) async throws {
        let wsUrlString = "wss://\(ipAddress):3001"
        guard let url = URL(string: wsUrlString) else {
            throw URLError(.badURL)
        }

        let delegate = LgWebSocketDelegate(expectedSha256: expectedCertSha256) { [weak self] certSha256 in
            Task { @MainActor in
                ConnectionLogStore.shared.addLog("LGTV: TOFU Certificate fingerprint captured")
                if self?.expectedCertSha256 == nil {
                    self?.expectedCertSha256 = certSha256
                    KeychainHelper.shared.save(key: "lg_cert_sha256", value: certSha256)
                    ConnectionLogStore.shared.addLog("LGTV: Saved certificate fingerprint to Keychain")
                }
            }
        }

        let config = URLSessionConfiguration.default
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        self.urlSession = session

        connectionState = .waitingForApproval
        feedbackMessage = "Please accept connection on LG TV..."
        ConnectionLogStore.shared.addLog("LGTV: Waiting for TV acceptance...")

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

            sendRegisterMessage(task: task)
            listenForMainMessages(task: task, sessionId: sessionId)
        }
    }

    public func disconnect() async {
        ConnectionLogStore.shared.addLog("LGTV: Disconnecting user session...")
        connectionSessionId = UUID()
        connectionAttempt?.cancel()
        connectionAttempt = nil
        retryTask?.cancel()
        retryTask = nil
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        pointerSocketTask?.cancel(with: .normalClosure, reason: nil)
        pointerSocketTask = nil
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
        isConnectedOnce = false
        isRetrying = false
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard case .connected = connectionState else {
            feedbackMessage = "Chưa kết nối TV"
            ConnectionLogStore.shared.addLog("LGTV: Command ignored, not connected.")
            return
        }

        switch command {
        case .mute, .muteOn, .muteOff:
            let muted = command == .mute ? !isMuted : command == .muteOn
            let reqId = "\(commandIdCounter)"
            commandIdCounter += 1
            guard let json = LgMessageBuilder.buildSsapRequest(uri: "ssap://audio/setMute", id: reqId, payload: ["mute": muted]) else { return }
            do {
                try await webSocketTask?.send(.string(json))
                isMuted = muted
                feedbackMessage = "Sent: \(command)"
                ConnectionLogStore.shared.addLog("LGTV: Sent setMute \(muted)")
            } catch {
                feedbackMessage = "Failed to send command"
                handleConnectionLoss()
            }
            return
        case .text(let str):
            let reqId = "\(commandIdCounter)"
            commandIdCounter += 1
            guard let jsonString = LgMessageBuilder.buildInsertTextRequest(text: str, id: reqId) else { return }
            try? await webSocketTask?.send(.string(jsonString))
            ConnectionLogStore.shared.addLog("LGTV: Sent text input")
            feedbackMessage = "Sent text"
            return
        case .backspace:
            let payload = LgMessageBuilder.buildPointerButtonPayload(name: "BACKSPACE")
            try? await pointerSocketTask?.send(.string(payload))
            feedbackMessage = "Backspace"
            return
        case .enter:
            let payload = LgMessageBuilder.buildPointerButtonPayload(name: "ENTER")
            try? await pointerSocketTask?.send(.string(payload))
            feedbackMessage = "Enter"
            return
        default:
            break
        }

        let mapping = LgKeyMapper.mapCommand(command)

        if let uri = mapping.uri {
            let reqId = "\(commandIdCounter)"
            commandIdCounter += 1
            guard let jsonString = LgMessageBuilder.buildSsapRequest(uri: uri, id: reqId) else { return }
            do {
                try await webSocketTask?.send(.string(jsonString))
                ConnectionLogStore.shared.addLog("LGTV: Sent command \(command)")
                feedbackMessage = "Sent: \(command)"
            } catch {
                ConnectionLogStore.shared.addLog("LGTV: Failed to send command")
                feedbackMessage = "Failed to send command"
                handleConnectionLoss()
            }
        } else if let pointerKey = mapping.pointerKey {
            guard let pointerSocket = pointerSocketTask else {
                feedbackMessage = "Pointer socket not ready"
                return
            }
            let payload = LgMessageBuilder.buildPointerButtonPayload(name: pointerKey)
            do {
                try await pointerSocket.send(.string(payload))
                ConnectionLogStore.shared.addLog("LGTV: Sent pointer command \(command)")
                feedbackMessage = "Sent: \(command)"
            } catch {
                ConnectionLogStore.shared.addLog("LGTV: Pointer socket not ready")
                feedbackMessage = "Pointer socket not ready"
            }
        } else {
            ConnectionLogStore.shared.addLog("LGTV: Command not supported: \(command)")
            feedbackMessage = "Command not supported on LG TV"
        }
    }

    public func fetchInstalledApps() async {
        let reqId = "list_apps_\(commandIdCounter)"
        commandIdCounter += 1
        guard let jsonString = LgMessageBuilder.buildListAppsRequest(id: reqId) else { return }
        try? await webSocketTask?.send(.string(jsonString))
        ConnectionLogStore.shared.addLog("LGTV: Requested listApps from TV")
    }

    public func launchApp(appId: String) async -> Bool {
        guard case .connected = connectionState else {
            ConnectionLogStore.shared.addLog("LGTV: Cannot launch app, not connected.")
            return false
        }
        let reqId = "launch_\(commandIdCounter)"
        commandIdCounter += 1
        guard let jsonString = LgMessageBuilder.buildLaunchAppRequest(appId: appId, id: reqId) else { return false }

        return await withCheckedContinuation { continuation in
            pendingLaunchContinuations[reqId] = continuation
            Task {
                do {
                    try await webSocketTask?.send(.string(jsonString))
                    ConnectionLogStore.shared.addLog("LGTV: Sent launch request for app \(appId) (id: \(reqId))")
                } catch {
                    ConnectionLogStore.shared.addLog("LGTV: Failed to send launch request for app \(appId): \(error.localizedDescription)")
                    if let cont = pendingLaunchContinuations.removeValue(forKey: reqId) {
                        cont.resume(returning: false)
                    }
                }
            }

            Task {
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                if let cont = pendingLaunchContinuations.removeValue(forKey: reqId) {
                    ConnectionLogStore.shared.addLog("LGTV: Launch app timeout (10s) for id \(reqId)")
                    cont.resume(returning: false)
                }
            }
        }
    }

    private func handleConnectionLoss() {
        guard isConnectedOnce, !currentIp.isEmpty, !isRetrying else { return }
        isRetrying = true
        let ip = currentIp
        let sessionId = connectionSessionId
        ConnectionLogStore.shared.addLog("LGTV: Connection dropped unexpectedly. Attempting auto-reconnect (max 5 attempts)...")
        retryTask = Task { @MainActor in
            do {
                try await RetryManager.retryOperation(maxAttempts: 5, delay: 2.0) {
                    try Task.checkCancellation()
                    let isValid = await MainActor.run {
                        self.connectionSessionId == sessionId && self.isConnectedOnce
                    }
                    guard isValid else { throw URLError(.cancelled) }
                    try await self.performConnection(ipAddress: ip, sessionId: sessionId)
                }
            } catch {
                guard self.connectionSessionId == sessionId else { return }
                ConnectionLogStore.shared.addLog("LGTV: Auto-reconnect failed after 5 attempts: \(error.localizedDescription)")
                self.connectionState = .error(message: "Connection failed after 5 attempts")
                self.feedbackMessage = "Connection failed"
            }
            self.isRetrying = false
        }
    }

    private func sendRegisterMessage(task: URLSessionWebSocketTask) {
        guard let jsonString = LgMessageBuilder.buildRegisterMessage(clientKey: clientKey) else { return }
        Task {
            try? await task.send(.string(jsonString))
        }
    }

    private func listenForMainMessages(task: URLSessionWebSocketTask, sessionId: UUID) {
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self = self, self.connectionSessionId == sessionId else { return }
                switch result {
                case .success(let message):
                    switch message {
                    case .string(let text):
                        self.handleMainMessage(text, task: task, sessionId: sessionId)
                    default:
                        break
                    }
                    self.listenForMainMessages(task: task, sessionId: sessionId)
                case .failure(let error):
                    ConnectionLogStore.shared.addLog("LGTV: WebSocket error: \(error.localizedDescription)")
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

    private func handleMainMessage(_ text: String, task: URLSessionWebSocketTask, sessionId: UUID) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String else {
            return
        }

        ConnectionLogStore.shared.addLog("LGTV: WS Event type: \(type)")

        let resId = json["id"] as? String ?? ""
        if let cont = pendingLaunchContinuations.removeValue(forKey: resId) {
            let payload = json["payload"] as? [String: Any]
            let returnValue = payload?["returnValue"] as? Bool ?? (type == "response" && json["error"] == nil)
            cont.resume(returning: returnValue)
            return
        }

        if type == "registered" {
            if let payload = json["payload"] as? [String: Any], let key = payload["client-key"] as? String {
                self.clientKey = key
                KeychainHelper.shared.save(key: "lg_client_key", value: key)
                ConnectionLogStore.shared.addLog("LGTV: Saved client-key to Keychain")
            }
            connectionState = .connected(deviceName: "LG webOS TV")
            feedbackMessage = "Connected to LG webOS TV"
            isConnectedOnce = true
            isRetrying = false
            ConnectionLogStore.shared.addLog("LGTV: Connected successfully")

            requestPointerInputSocket(task: task)
            Task {
                await fetchInstalledApps()
            }

            connectionAttempt?.finish()
            connectionAttempt = nil
        } else if type == "error" {
            let errorDesc = json["error"] as? String ?? "Rejected"
            ConnectionLogStore.shared.addLog("LGTV: Rejected: \(errorDesc)")
            connectionState = .error(message: errorDesc)
            feedbackMessage = "Rejected on TV: \(errorDesc)"

            connectionAttempt?.finish(throwing: NSError(domain: "LGTV", code: 401, userInfo: [NSLocalizedDescriptionKey: errorDesc]))
            connectionAttempt = nil
        } else if type == "response" {
            if let payload = json["payload"] as? [String: Any], let socketPath = payload["socketPath"] as? String {
                connectPointerSocket(path: socketPath)
            } else {
                let parsed = LgAppParser.parseListAppsResponse(text)
                if !parsed.isEmpty {
                    self.installedApps = parsed
                    ConnectionLogStore.shared.addLog("LGTV: Loaded \(parsed.count) installed apps from TV via listApps")
                }
            }
        }
    }

    private func requestPointerInputSocket(task: URLSessionWebSocketTask) {
        let reqId = "\(commandIdCounter)"
        commandIdCounter += 1
        guard let jsonString = LgMessageBuilder.buildSsapRequest(uri: "ssap://com.webos.service.networkinput/getPointerInputSocket", id: reqId) else { return }
        Task {
            try? await task.send(.string(jsonString))
        }
    }

    private func connectPointerSocket(path: String) {
        guard let url = URL(string: path) else { return }
        let delegate = LgWebSocketDelegate(
            expectedSha256: expectedCertSha256,
            onCertCaptured: { [weak self] certSha256 in
                Task { @MainActor in
                    ConnectionLogStore.shared.addLog("LGTV: Pointer TOFU Certificate fingerprint captured")
                    if self?.expectedCertSha256 == nil {
                        self?.expectedCertSha256 = certSha256
                        KeychainHelper.shared.save(key: "lg_cert_sha256", value: certSha256)
                    }
                }
            },
            onOpen: {
                Task { @MainActor in
                    ConnectionLogStore.shared.addLog("LGTV: Pointer socket connected (didOpen)")
                }
            },
            onError: { error in
                Task { @MainActor in
                    ConnectionLogStore.shared.addLog("LGTV: Pointer socket error: \(error.localizedDescription)")
                }
            }
        )
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: nil)
        let task = session.webSocketTask(with: url)
        self.pointerSocketTask = task
        task.resume()
    }
}

private final class LgWebSocketDelegate: NSObject, URLSessionWebSocketDelegate, Sendable {
        private let expectedSha256: String?
        private let onCertCaptured: @Sendable (String) -> Void
        private let onOpen: (@Sendable () -> Void)?
        private let onError: (@Sendable (Error) -> Void)?

        init(
            expectedSha256: String?,
            onCertCaptured: @escaping @Sendable (String) -> Void,
            onOpen: (@Sendable () -> Void)? = nil,
            onError: (@Sendable (Error) -> Void)? = nil
        ) {
            self.expectedSha256 = expectedSha256
            self.onCertCaptured = onCertCaptured
            self.onOpen = onOpen
            self.onError = onError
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

        func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
            onOpen?()
        }

        func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
            if let error = error {
                onError?(error)
            }
        }

        private func sha256Hex(_ data: Data) -> String {
            var hash = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
            data.withUnsafeBytes {
                _ = CC_SHA256($0.baseAddress, CC_LONG(data.count), &hash)
            }
            return hash.map { String(format: "%02x", $0) }.joined()
        }
    }
#endif
