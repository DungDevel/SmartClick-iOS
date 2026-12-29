#if canImport(SwiftUI)
import Foundation
import Combine
import Security
import SmartClickCore

@MainActor
public class LgWebOsController: ObservableObject, ITvController {
    @Published public var connectionState: TvConnectionState = .disconnected
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var feedbackMessage: String? = nil
    @Published public var manualIpInput: String = "192.168.1.50"

    private var clientKey: String? = nil
    private var expectedCertSha256: String? = nil
    private var webSocketTask: URLSessionWebSocketTask? = nil
    private var pointerSocketTask: URLSessionWebSocketTask? = nil
    private var urlSession: URLSession? = nil
    private var commandIdCounter = 1

    public init() {
        self.clientKey = KeychainHelper.shared.read(key: "lg_client_key")
        self.expectedCertSha256 = KeychainHelper.shared.read(key: "lg_cert_sha256")
    }

    public func connect(ipAddress: String) async {
        connectionState = .connecting
        feedbackMessage = "Connecting to LG TV at \(ipAddress)..."

        let wsUrlString = "wss://\(ipAddress):3001"
        guard let url = URL(string: wsUrlString) else {
            connectionState = .error(message: "Invalid URL")
            return
        }

        let delegate = LgWebSocketDelegate(expectedSha256: expectedCertSha256) { [weak self] certSha256 in
            Task { @MainActor in
                if self?.expectedCertSha256 == nil {
                    self?.expectedCertSha256 = certSha256
                    KeychainHelper.shared.save(key: "lg_cert_sha256", value: certSha256)
                }
            }
        }

        let config = URLSessionConfiguration.default
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        self.urlSession = session

        connectionState = .waitingForApproval
        feedbackMessage = "Please accept connection on LG TV..."

        let task = session.webSocketTask(with: url)
        self.webSocketTask = task
        task.resume()

        sendRegisterMessage(task: task)
        listenForMainMessages(task: task)
    }

    public func disconnect() async {
        webSocketTask?.cancel(with: .normalClosure, reason: nil)
        webSocketTask = nil
        pointerSocketTask?.cancel(with: .normalClosure, reason: nil)
        pointerSocketTask = nil
        connectionState = .disconnected
        feedbackMessage = "Disconnected"
    }

    public func sendCommand(_ command: RemoteCommand) async {
        let mapping = LgKeyMapper.mapCommand(command)

        if let uri = mapping.uri {
            let reqId = "\(commandIdCounter)"
            commandIdCounter += 1
            guard let jsonString = LgMessageBuilder.buildSsapRequest(uri: uri, id: reqId) else { return }
            do {
                try await webSocketTask?.send(.string(jsonString))
                feedbackMessage = "Sent: \(command)"
            } catch {
                feedbackMessage = "Failed to send command"
            }
        } else if let pointerKey = mapping.pointerKey {
            let payload = LgMessageBuilder.buildPointerButtonPayload(name: pointerKey)
            do {
                try await pointerSocketTask?.send(.string(payload))
                feedbackMessage = "Sent: \(command)"
            } catch {
                feedbackMessage = "Pointer socket not ready"
            }
        } else {
            feedbackMessage = "Command not supported on LG TV"
        }
    }

    private func sendRegisterMessage(task: URLSessionWebSocketTask) {
        guard let jsonString = LgMessageBuilder.buildRegisterMessage(clientKey: clientKey) else { return }
        Task {
            try? await task.send(.string(jsonString))
        }
    }

    private func listenForMainMessages(task: URLSessionWebSocketTask) {
        task.receive { [weak self] result in
            Task { @MainActor in
                guard let self = self else { return }
                switch result {
                case .success(let message):
                    switch message {
                    case .string(let text):
                        self.handleMainMessage(text, task: task)
                    default:
                        break
                    }
                    self.listenForMainMessages(task: task)
                case .failure(let error):
                    self.connectionState = .error(message: error.localizedDescription)
                    self.feedbackMessage = "Connection error"
                @unknown default:
                    break
                }
            }
        }
    }

    private func handleMainMessage(_ text: String, task: URLSessionWebSocketTask) {
        guard let data = text.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String else {
            return
        }

        if type == "registered" {
            if let payload = json["payload"] as? [String: Any], let key = payload["client-key"] as? String {
                self.clientKey = key
                KeychainHelper.shared.save(key: "lg_client_key", value: key)
            }
            connectionState = .connected(deviceName: "LG webOS TV")
            feedbackMessage = "Connected to LG webOS TV"

            requestPointerInputSocket(task: task)
        } else if type == "error" {
            let errorDesc = json["error"] as? String ?? "Rejected"
            connectionState = .error(message: errorDesc)
            feedbackMessage = "Rejected on TV: \(errorDesc)"
        } else if type == "response" {
            if let payload = json["payload"] as? [String: Any], let socketPath = payload["socketPath"] as? String {
                connectPointerSocket(path: socketPath)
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
        let session = URLSession(configuration: .default)
        let task = session.webSocketTask(with: url)
        self.pointerSocketTask = task
        task.resume()
    }
}

private final class LgWebSocketDelegate: NSObject, URLSessionWebSocketDelegate, Sendable {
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
