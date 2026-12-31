#if canImport(SwiftUI) && canImport(Network) && canImport(Security)
import SwiftUI
import Network
import Security
import CryptoKit
import SmartClickCore

@MainActor
public class AndroidTvPairingSession: ObservableObject {
    @Published public var pairingState: PairingState = .idle
    @Published public var feedbackMessage: String = ""

    public enum PairingState: Equatable {
        case idle
        case connecting
        case waitingForPin
        case pairing
        case success
        case failed(String)
    }

    private var connection: NWConnection?
    private var currentIp: String = ""
    private var serverCertSha256: String?
    private var serverPublicKeyModulus: Data?
    private var serverPublicKeyExponent: Data?
    private var clientModulus: Data?
    private var clientExponent: Data?
    private var pendingPin: String = ""
    private var watchdog: Task<Void, Never>?

    private func armTimeout(_ seconds: UInt64) {
        watchdog?.cancel()
        watchdog = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
            guard !Task.isCancelled else { return }
            self?.failPairing("Timeout")
        }
    }

    public func startPairing(ipAddress: String) {
        self.currentIp = ipAddress
        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            pairingState = .failed("Invalid local IP address")
            feedbackMessage = "Invalid local IP address"
            ConnectionLogStore.shared.addLog("AndroidTV: Failed - Not a local network IP")
            return
        }

        pairingState = .connecting
        feedbackMessage = "Connecting to Android TV at \(ipAddress)..."
        ConnectionLogStore.shared.addLog("AndroidTV: Connecting to \(ipAddress)")

        let host = NWEndpoint.Host(ipAddress)
        let port = NWEndpoint.Port(rawValue: 6467) ?? NWEndpoint.Port(integerLiteral: 6467)

        guard let identity = AndroidTvCertificateManager.shared.getOrGenerateClientIdentity() else {
            pairingState = .failed("Failed to generate client identity")
            feedbackMessage = "Certificate error"
            return
        }

        let tag = "com.smartclick.androidtv.clientkey".data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassKey,
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrApplicationTag as String: tag,
            kSecReturnRef as String: true
        ]
        var item: CFTypeRef?
        let keychainStatus = SecItemCopyMatching(query as CFDictionary, &item)
        if keychainStatus == errSecSuccess, let unwrapped = item, CFGetTypeID(unwrapped) == SecKeyGetTypeID() {
            let privateKey = unwrapped as! SecKey
            if let pubKey = SecKeyCopyPublicKey(privateKey),
               let pubData = SecKeyCopyExternalRepresentation(pubKey, nil) as Data?,
               let (mod, exp) = AndroidTvPairingCrypto.parseRsaPKCS1PublicKey(pubData) {
                self.clientModulus = mod
                self.clientExponent = exp
            }
        } else {
            ConnectionLogStore.shared.addLog("AndroidTV: Keychain read error OSStatus \(keychainStatus)")
        }

        let tlsOptions = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tlsOptions.securityProtocolOptions, identity)

        sec_protocol_options_set_verify_block(tlsOptions.securityProtocolOptions, { [weak self] (metadata, trust, completion) in
            guard let self = self else {
                completion(false)
                return
            }
            let secTrust = sec_trust_copy_ref(trust).takeRetainedValue()
            var error: CFError?
            _ = SecTrustEvaluateWithError(secTrust, &error)
            if let cert = SecTrustGetCertificateAtIndex(secTrust, 0) {
                let certData = SecCertificateCopyData(cert) as Data
                let hash = self.sha256(certData)
                let hexHash = hash.map { String(format: "%02x", $0) }.joined()
                Task { @MainActor in
                    self.serverCertSha256 = hexHash
                }
                if let pubKey = SecTrustCopyKey(secTrust),
                   let pubData = SecKeyCopyExternalRepresentation(pubKey, nil) as Data?,
                   let (mod, exp) = AndroidTvPairingCrypto.parseRsaPKCS1PublicKey(pubData) {
                    Task { @MainActor in
                        self.serverPublicKeyModulus = mod
                        self.serverPublicKeyExponent = exp
                    }
                }
            }
            completion(true)
        }, DispatchQueue.main)

        let parameters = NWParameters(tls: tlsOptions, tcp: NWProtocolTCP.Options())
        connection = NWConnection(host: host, port: port, using: parameters)

        connection?.stateUpdateHandler = { [weak self] newState in
            Task { @MainActor in
                guard let self = self else { return }
                switch newState {
                case .ready:
                    Task {
                        await self.performStep1(ipAddress: ipAddress)
                    }
                case .failed(let error):
                    self.failPairing(error.localizedDescription)
                case .cancelled:
                    break
                default:
                    break
                }
            }
        }

        connection?.start(queue: .global())
        armTimeout(15)
    }

    public func providePin(_ pin: String) {
        let trimmed = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count == 6 else {
            pairingState = .failed("Invalid PIN length")
            feedbackMessage = "Invalid PIN length"
            return
        }
        self.pendingPin = trimmed
        armTimeout(10)
        pairingState = .pairing
        feedbackMessage = "Sending secret..."
        Task {
            await performStep2(pin: trimmed)
        }
    }

    public func cancel() {
        watchdog?.cancel()
        connection?.cancel()
        connection = nil
        pairingState = .idle
        feedbackMessage = "Cancelled"
        ConnectionLogStore.shared.addLog("AndroidTV: Pairing cancelled")
    }

    private func performStep1(ipAddress: String) async {
        do {
            let req = AndroidTvProtobuf.OuterMessage(
                protocolVersion: 2,
                status: .ok,
                pairingRequest: AndroidTvProtobuf.PairingRequest(serviceName: "atvremote", clientName: "SmartClick")
            )
            try await withTimeout(seconds: 10, operation: { try await self.sendAsync(req) })

            guard let ack = try await withTimeout(seconds: 10, operation: { try await self.receiveAsync() }), ack.status == .ok, ack.pairingRequestAck != nil else {
                failPairing("Invalid PairingRequestAck")
                return
            }

            let options = AndroidTvProtobuf.OuterMessage(
                protocolVersion: 2,
                status: .ok,
                options: AndroidTvProtobuf.Options(
                    inputEncodings: [AndroidTvProtobuf.EncodingOption(type: 3, symbolLength: 6)],
                    preferredRole: 1
                )
            )
            try await withTimeout(seconds: 10, operation: { try await self.sendAsync(options) })

            guard let sOpt = try await withTimeout(seconds: 10, operation: { try await self.receiveAsync() }), sOpt.status == .ok, sOpt.options != nil else {
                failPairing("Invalid Options from server")
                return
            }

            let config = AndroidTvProtobuf.OuterMessage(
                protocolVersion: 2,
                status: .ok,
                configuration: AndroidTvProtobuf.Configuration(
                    encoding: AndroidTvProtobuf.EncodingOption(type: 3, symbolLength: 6),
                    clientRole: 1
                )
            )
            try await withTimeout(seconds: 10, operation: { try await self.sendAsync(config) })

            guard let cAck = try await withTimeout(seconds: 10, operation: { try await self.receiveAsync() }), cAck.status == .ok, cAck.configurationAck else {
                failPairing("Invalid ConfigurationAck")
                return
            }

            pairingState = .waitingForPin
            armTimeout(60)
            feedbackMessage = "Enter 6-character PIN shown on TV"
            ConnectionLogStore.shared.addLog("AndroidTV: ConfigurationAck received, waiting for PIN input")

        } catch {
            failPairing(error.localizedDescription)
        }
    }

    private func performStep2(pin: String) async {
        do {
            guard let cm = self.clientModulus, let ce = self.clientExponent,
                  let sm = self.serverPublicKeyModulus, let se = self.serverPublicKeyExponent else {
                failPairing("Missing public keys")
                return
            }

            let inputBytes = AndroidTvPairingCrypto.generateSecretInput(
                clientModulus: cm,
                clientExponent: ce,
                serverModulus: sm,
                serverExponent: se,
                pin: pin
            )
            let secretBytes = Data(SHA256.hash(data: inputBytes))

            if !AndroidTvPairingCrypto.verifyPin(pin, secretHash: secretBytes) {
                failPairing("Wrong PIN code")
                ConnectionLogStore.shared.addLog("AndroidTV: Wrong PIN code verification failed")
                return
            }

            let secretMsg = AndroidTvProtobuf.OuterMessage(
                protocolVersion: 2,
                status: .ok,
                secret: secretBytes
            )
            try await withTimeout(seconds: 10, operation: { try await self.sendAsync(secretMsg) })

            guard let sAck = try await withTimeout(seconds: 10, operation: { try await self.receiveAsync() }), sAck.status == .ok, sAck.secretAck != nil else {
                failPairing("SecretAck failed or invalid")
                return
            }

            pairingState = .success
            watchdog?.cancel()
            feedbackMessage = "Pairing successful!"
            ConnectionLogStore.shared.addLog("AndroidTV: Pairing successful")
            KeychainHelper.shared.delete(key: "androidtv_cert_sha256_\(currentIp)")
            KeychainHelper.shared.delete(key: "androidtv_cert_sha256")

            let store = TvDeviceStore.shared
            if let old = store.devices.first(where: { $0.ipAddress == currentIp }) {
                _ = try? store.removeDevice(id: old.id)
            }
            do {
                try store.addDevice(SavedTvDevice(name: "Android TV", ipAddress: currentIp, protocolType: "androidtv", isActive: true))
            } catch {
                pairingState = .failed("Free plan: remove the old TV first")
                feedbackMessage = "Free plan: remove the old TV first"
                return
            }
            UserDefaults.standard.set("androidtv", forKey: "tvProtocol")
            

        } catch {
            failPairing(error.localizedDescription)
        }
    }

    private func sendAsync(_ message: AndroidTvProtobuf.OuterMessage) async throws {
        let data = message.serialized()
        let framed = AndroidTvProtobuf.encodeDelimited(payload: data)
        let conn = self.connection
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            conn?.send(content: framed, completion: .contentProcessed({ error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }))
        }
    }

    private func receiveAsync() async throws -> AndroidTvProtobuf.OuterMessage? {
        let conn = self.connection
        let framingBuffer = AndroidTvProtobuf.AndroidTvFramingBuffer()
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<AndroidTvProtobuf.OuterMessage?, Error>) in
            func readChunk() {
                conn?.receive(minimumIncompleteLength: 1, maximumLength: 4096) { content, _, _, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                        return
                    }
                    guard let data = content, !data.isEmpty else {
                        continuation.resume(returning: nil)
                        return
                    }
                    framingBuffer.append(data)
                    if let payload = framingBuffer.nextMessage() {
                        let msg = AndroidTvProtobuf.OuterMessage.parse(from: payload)
                        continuation.resume(returning: msg)
                    } else {
                        readChunk()
                    }
                }
            }
            readChunk()
        }
    }

    private func withTimeout<T: Sendable>(seconds: TimeInterval, operation: @escaping @Sendable () async throws -> T) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw NSError(domain: "AndroidTvPairing", code: -1, userInfo: [NSLocalizedDescriptionKey: "Timeout"])
            }
            let result = try await group.next()!
            group.cancelAll()
            return result
        }
    }

    private func failPairing(_ reason: String) {
        guard connection != nil else { return }
        watchdog?.cancel()
        pairingState = .failed(reason)
        feedbackMessage = reason
        ConnectionLogStore.shared.addLog("AndroidTV: Failed - \(reason)")
        connection?.cancel()
        connection = nil
    }

    private func sha256(_ data: Data) -> Data {
        let digest = SHA256.hash(data: data)
        return Data(digest)
    }
}
#endif
