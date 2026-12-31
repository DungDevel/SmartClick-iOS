#if canImport(SwiftUI) && canImport(Network) && canImport(Security)
import Foundation
import Combine
import Network
import Security
import CryptoKit
import SmartClickCore

@MainActor
public class AndroidTvController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil

    private var connection: NWConnection?
    private var currentIp: String = ""
    private var connectionSessionId: UUID = UUID()
    private var configuredCode1: Int32 = 611
    private var watchdog: Task<Void, Never>?
    private var isConnectedOnce: Bool = false
    private var isRetrying: Bool = false
    private var isCertError: Bool = false

    public init() {}

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        let sessionId = UUID()
        self.connectionSessionId = sessionId
        watchdog?.cancel()
        watchdog = nil
        connection?.cancel()
        connection = nil
        isCertError = false

        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            connectionState = .error(message: "Not a local network IP")
            feedbackMessage = "Invalid local IP address"
            return
        }

        connectionState = .connecting
        feedbackMessage = "Connecting to Android TV at \(ipAddress)..."
        ConnectionLogStore.shared.addLog("AndroidTV: Connecting to IP \(ipAddress)")

        // Requirement 4: Start 16s timeout immediately from the start of connect()
        armTimeout(16, sessionId: sessionId)

        guard let identity = AndroidTvCertificateManager.shared.getOrGenerateClientIdentity() else {
            connectionState = .error(message: "Client identity error")
            feedbackMessage = "Failed to generate client identity"
            return
        }

        let host = NWEndpoint.Host(ipAddress)
        let port = NWEndpoint.Port(rawValue: 6466) ?? NWEndpoint.Port(integerLiteral: 6466)

        let tlsOptions = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tlsOptions.securityProtocolOptions, identity)
        sec_protocol_options_set_verify_block(tlsOptions.securityProtocolOptions, { [weak self] (_, trust, completion) in
            guard let self = self else {
                completion(false)
                return
            }
            let secTrust = sec_trust_copy_ref(trust).takeRetainedValue()
            var error: CFError?
            _ = SecTrustEvaluateWithError(secTrust, &error)

            guard let cert = SecTrustGetCertificateAtIndex(secTrust, 0) else {
                ConnectionLogStore.shared.addLog("AndroidTV: Certificate not found in trust chain")
                Task { @MainActor in self.isCertError = true }
                completion(false)
                return
            }

            let certData = SecCertificateCopyData(cert) as Data
            let hash = SHA256.hash(data: certData)
            let hexHash = hash.map { String(format: "%02x", $0) }.joined()

            let keyIp = "androidtv_cert_sha256_\(ipAddress)"
            let savedCert = KeychainHelper.shared.read(key: keyIp) ?? KeychainHelper.shared.read(key: "androidtv_cert_sha256")

            if let saved = savedCert {
                if saved != hexHash {
                    ConnectionLogStore.shared.addLog("AndroidTV: Certificate fingerprint mismatch!")
                    Task { @MainActor in self.isCertError = true }
                    completion(false)
                } else {
                    ConnectionLogStore.shared.addLog("AndroidTV: Certificate fingerprint verified successfully")
                    completion(true)
                }
            } else {
                KeychainHelper.shared.save(key: keyIp, value: hexHash)
                KeychainHelper.shared.save(key: "androidtv_cert_sha256", value: hexHash)
                ConnectionLogStore.shared.addLog("AndroidTV: Saved certificate fingerprint to Keychain")
                completion(true)
            }
        }, DispatchQueue.main)

        let parameters = NWParameters(tls: tlsOptions, tcp: NWProtocolTCP.Options())
        let nwConn = NWConnection(host: host, port: port, using: parameters)
        self.connection = nwConn

        nwConn.stateUpdateHandler = { [weak self] newState in
            Task { @MainActor in
                guard let self = self, self.connectionSessionId == sessionId else { return }
                switch newState {
                case .ready:
                    ConnectionLogStore.shared.addLog("AndroidTV: TLS connection established on port 6466")
                    self.startReceiving(conn: nwConn, sessionId: sessionId)
                case .failed(let error):
                    if self.isCertError {
                        self.connectionState = .error(message: "Certificate verification failed")
                        self.feedbackMessage = "Certificate fingerprint mismatch"
                    } else {
                        self.connectionState = .error(message: error.localizedDescription)
                        self.feedbackMessage = "Connection failed: \(error.localizedDescription)"
                    }
                    ConnectionLogStore.shared.addLog("AndroidTV: Connection failed - \(error.localizedDescription)")
                    self.handleConnectionLoss()
                case .cancelled:
                    break
                default:
                    break
                }
            }
        }

        nwConn.start(queue: .global())
    }

    public func disconnect() async {
        connectionSessionId = UUID()
        watchdog?.cancel()
        watchdog = nil
        connection?.cancel()
        connection = nil
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
        isConnectedOnce = false
        isRetrying = false
        ConnectionLogStore.shared.addLog("AndroidTV: Disconnected by user")
    }

    public func sendCommand(_ command: RemoteCommand) async {
        guard case .connected = connectionState else {
            feedbackMessage = "TV is not connected"
            ConnectionLogStore.shared.addLog("AndroidTV: Command ignored, not connected.")
            return
        }

        guard let keyCode = AndroidTvKeyMapper.mapCommand(command) else {
            feedbackMessage = "Command not supported on Android TV"
            ConnectionLogStore.shared.addLog("AndroidTV: Unsupported command \(command)")
            return
        }

        let keyInject = AndroidTvRemoteMessage.KeyInject(keyCode: keyCode, direction: 3) // SHORT = 3
        let remoteMsg = AndroidTvRemoteMessage(keyInject: keyInject)
        let payload = remoteMsg.serialized()
        let framed = AndroidTvProtobuf.encodeDelimited(payload: payload)

        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                connection?.send(content: framed, completion: .contentProcessed({ error in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume()
                    }
                }))
            }
            feedbackMessage = "Sent command"
            ConnectionLogStore.shared.addLog("AndroidTV: Sent key command code \(keyCode)")
        } catch {
            feedbackMessage = "Failed to send command"
            ConnectionLogStore.shared.addLog("AndroidTV: Send command error - \(error.localizedDescription)")
        }
    }

    private func startReceiving(conn: NWConnection, sessionId: UUID) {
        let framingBuffer = AndroidTvProtobuf.AndroidTvFramingBuffer()

        func receiveLoop() {
            conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] content, _, isComplete, error in
                Task { @MainActor in
                    guard let self = self, self.connectionSessionId == sessionId else { return }
                    if error != nil || isComplete {
                        self.handleConnectionLoss()
                        return
                    }
                    if let data = content, !data.isEmpty {
                        self.armTimeout(16, sessionId: sessionId)
                        framingBuffer.append(data)
                        while let payload = framingBuffer.nextMessage() {
                            if let msg = AndroidTvRemoteMessage.parse(from: payload) {
                                self.handleMessage(msg, conn: conn, sessionId: sessionId)
                            }
                        }
                    }
                    receiveLoop()
                }
            }
        }
        receiveLoop()
    }

    private func handleMessage(_ message: AndroidTvRemoteMessage, conn: NWConnection, sessionId: UUID) {
        if message.start != nil {
            connectionState = .connected(deviceName: "Android TV")
            feedbackMessage = "Connected to Android TV"
            isConnectedOnce = true
            isRetrying = false
            ConnectionLogStore.shared.addLog("AndroidTV: Received start, state set to connected")
        }

        if let cfg = message.configure {
            self.configuredCode1 = 611 & cfg.code1
            ConnectionLogStore.shared.addLog("AndroidTV: Received configure, stored code1")
        }

        if let reply = AndroidTvRemoteMessage.handleIncomingMessage(message, configuredCode1: self.configuredCode1) {
            let payload = reply.serialized()
            let framed = AndroidTvProtobuf.encodeDelimited(payload: payload)
            conn.send(content: framed, completion: .contentProcessed({ error in
                if let error = error {
                    ConnectionLogStore.shared.addLog("AndroidTV: Failed to send reply - \(error.localizedDescription)")
                }
            }))
        }
    }

    private func handleConnectionLoss() {
        guard !isRetrying else { return }
        if isCertError {
            connectionState = .error(message: "Certificate error")
            feedbackMessage = "Certificate fingerprint mismatch"
            return
        }
        if isConnectedOnce {
            isRetrying = true
            Task {
                do {
                    try await RetryManager.retryOperation(maxAttempts: 5, delay: 1.0) {
                        let isValid = await MainActor.run {
                            self.connectionSessionId != UUID() && self.isConnectedOnce
                        }
                        guard isValid else { throw URLError(.cancelled) }
                        await self.connect(ipAddress: self.currentIp)
                    }
                } catch {
                    guard self.connectionSessionId != UUID() else { return }
                    ConnectionLogStore.shared.addLog("AndroidTV: Auto-reconnect failed after 5 attempts")
                    self.connectionState = .error(message: "Connection failed after 5 attempts")
                    self.feedbackMessage = "Connection failed"
                }
                self.isRetrying = false
            }
        } else {
            connectionState = .error(message: "Connection lost")
            feedbackMessage = "Connection lost"
        }
    }

    private func armTimeout(_ seconds: UInt64, sessionId: UUID) {
        watchdog?.cancel()
        watchdog = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard !Task.isCancelled, let self = self, self.connectionSessionId == sessionId else { return }
            if ({ () -> Bool in switch self.connectionState { case .connected, .connecting, .waitingForApproval: return true; default: return false } }()) {
                self.connectionState = .error(message: "Connection timeout (16s)")
                self.feedbackMessage = "Connection timed out"
                ConnectionLogStore.shared.addLog("AndroidTV: Connection timeout (16s)")
                self.connection?.cancel()
                self.handleConnectionLoss()
            }
        }
    }
}
#endif
