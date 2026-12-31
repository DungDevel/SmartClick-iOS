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

    public init() {}

    public func connect(ipAddress: String) async {
        self.currentIp = ipAddress
        let sessionId = UUID()
        self.connectionSessionId = sessionId
        watchdog?.cancel()
        watchdog = nil
        connection?.cancel()
        connection = nil

        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            connectionState = .error(message: "Not a local network IP")
            feedbackMessage = "Invalid local IP address"
            return
        }

        connectionState = .connecting
        feedbackMessage = "Connecting to Android TV at \(ipAddress)..."
        ConnectionLogStore.shared.addLog("AndroidTV: Connecting to IP \(ipAddress)")

        guard let identity = AndroidTvCertificateManager.shared.getOrGenerateClientIdentity() else {
            connectionState = .error(message: "Client identity error")
            feedbackMessage = "Failed to generate client identity"
            return
        }

        let host = NWEndpoint.Host(ipAddress)
        let port = NWEndpoint.Port(rawValue: 6466) ?? NWEndpoint.Port(integerLiteral: 6466)

        let tlsOptions = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tlsOptions.securityProtocolOptions, identity)
        sec_protocol_options_set_verify_block(tlsOptions.securityProtocolOptions, { (_, trust, completion) in
            let secTrust = sec_trust_copy_ref(trust).takeRetainedValue()
            var error: CFError?
            _ = SecTrustEvaluateWithError(secTrust, &error)
            completion(true)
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
                    self.armTimeout(16, sessionId: sessionId)
                case .failed(let error):
                    self.connectionState = .error(message: error.localizedDescription)
                    self.feedbackMessage = "Connection failed: \(error.localizedDescription)"
                    ConnectionLogStore.shared.addLog("AndroidTV: Connection failed - \(error.localizedDescription)")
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
        ConnectionLogStore.shared.addLog("AndroidTV: Disconnected")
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
                        self.connectionState = .error(message: "Connection lost")
                        self.feedbackMessage = "Connection lost"
                        ConnectionLogStore.shared.addLog("AndroidTV: Connection lost or ended")
                        return
                    }
                    if let data = content, !data.isEmpty {
                        self.armTimeout(16, sessionId: sessionId) // Reset 16s timeout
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

    private func armTimeout(_ seconds: UInt64, sessionId: UUID) {
        watchdog?.cancel()
        watchdog = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard !Task.isCancelled, let self = self, self.connectionSessionId == sessionId else { return }
            if case .connected = self.connectionState {
                self.connectionState = .error(message: "Connection timeout (16s)")
                self.feedbackMessage = "Connection timed out"
                ConnectionLogStore.shared.addLog("AndroidTV: Connection timeout (16s inactivity)")
                self.connection?.cancel()
            } else if case .connecting = self.connectionState {
                self.connectionState = .error(message: "Connection timeout (16s)")
                self.feedbackMessage = "Connection timed out"
                ConnectionLogStore.shared.addLog("AndroidTV: Connection timeout (16s inactivity)")
                self.connection?.cancel()
            }
        }
    }
}
#endif
