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
    private var serverCertSha256: String?
    private var serverPublicKeyModulus: Data?
    private var serverPublicKeyExponent: Data?
    private var clientModulus: Data?
    private var clientExponent: Data?

    public func startPairing(ipAddress: String, pin: String) {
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
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let unwrapped = item, CFGetTypeID(unwrapped) == SecKeyGetTypeID() {
            let privateKey = unwrapped as! SecKey
            if let pubKey = SecKeyCopyPublicKey(privateKey),
               let pubData = SecKeyCopyExternalRepresentation(pubKey, nil) as Data? {
                let (mod, exp) = parseRsaPublicKeyDER(pubData)
                self.clientModulus = mod
                self.clientExponent = exp
            }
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
            if SecTrustEvaluateWithError(secTrust, &error) {
                if let cert = SecTrustGetCertificateAtIndex(secTrust, 0) {
                    let certData = SecCertificateCopyData(cert) as Data
                    let hash = self.sha256(certData)
                    let hexHash = hash.map { String(format: "%02x", $0) }.joined()
                    Task { @MainActor in
                        self.serverCertSha256 = hexHash
                    }
                    if let pubKey = SecTrustCopyKey(secTrust),
                       let pubData = SecKeyCopyExternalRepresentation(pubKey, nil) as Data? {
                        let (mod, exp) = self.parseRsaPublicKeyDER(pubData)
                        Task { @MainActor in
                            self.serverPublicKeyModulus = mod
                            self.serverPublicKeyExponent = exp
                        }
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
                        await self.performHandshake(ipAddress: ipAddress, pin: pin)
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
    }

    public func cancel() {
        connection?.cancel()
        connection = nil
        pairingState = .idle
        feedbackMessage = "Cancelled"
        ConnectionLogStore.shared.addLog("AndroidTV: Pairing cancelled")
    }

    private func performHandshake(ipAddress: String, pin: String) async {
        do {
            let req = AndroidTvProtobuf.OuterMessage(
                protocolVersion: 2,
                status: .ok,
                pairingRequest: AndroidTvProtobuf.PairingRequest(serviceName: "atvremote", clientName: "SmartClick")
            )
            try await sendAsync(req)

            guard let ack = try await receiveAsync(), ack.status == .ok, ack.pairingRequestAck != nil else {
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
            try await sendAsync(options)

            guard let sOpt = try await receiveAsync(), sOpt.status == .ok, sOpt.options != nil else {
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
            try await sendAsync(config)

            guard let cAck = try await receiveAsync(), cAck.status == .ok, cAck.configurationAck else {
                failPairing("Invalid ConfigurationAck")
                return
            }

            guard let cm = self.clientModulus, let ce = self.clientExponent,
                  let sm = self.serverPublicKeyModulus, let se = self.serverPublicKeyExponent else {
                failPairing("Missing public keys")
                return
            }

            let secretBytes = AndroidTvPairingCrypto.generateSecret(
                clientModulus: cm,
                clientExponent: ce,
                serverModulus: sm,
                serverExponent: se,
                pin: pin
            )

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
            try await sendAsync(secretMsg)

            guard let sAck = try await receiveAsync(), sAck.status == .ok, sAck.secretAck != nil else {
                failPairing("SecretAck failed or invalid")
                return
            }

            pairingState = .success
            feedbackMessage = "Pairing successful!"
            ConnectionLogStore.shared.addLog("AndroidTV: Pairing successful")
            if let certHash = self.serverCertSha256 {
                UserDefaults.standard.set(certHash, forKey: "android_tv_cert_sha256_\(ipAddress)")
            }

        } catch {
            failPairing(error.localizedDescription)
        }
    }

    private func sendAsync(_ message: AndroidTvProtobuf.OuterMessage) async throws {
        let data = message.serialized()
        let framed = AndroidTvProtobuf.encodeDelimited(payload: data)
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            connection?.send(content: framed, completion: .contentProcessed({ error in
                if let error = error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }))
        }
    }

    private func receiveAsync() async throws -> AndroidTvProtobuf.OuterMessage? {
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<AndroidTvProtobuf.OuterMessage?, Error>) in
            connection?.receive(minimumIncompleteLength: 1, maximumLength: 4096) { content, _, _, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let data = content else {
                    continuation.resume(returning: nil)
                    return
                }
                var offset = 0
                guard let len = AndroidTvProtobuf.decodeVarint(from: data, offset: &offset) else {
                    continuation.resume(returning: nil)
                    return
                }
                let end = offset + Int(len)
                guard end <= data.count else {
                    continuation.resume(returning: nil)
                    return
                }
                let payloadData = data[offset..<end]
                let msg = AndroidTvProtobuf.OuterMessage.parse(from: Data(payloadData))
                continuation.resume(returning: msg)
            }
        }
    }

    private func failPairing(_ reason: String) {
        pairingState = .failed(reason)
        feedbackMessage = reason
        ConnectionLogStore.shared.addLog("AndroidTV: Failed - \(reason)")
    }

    private func parseRsaPublicKeyDER(_ der: Data) -> (modulus: Data, exponent: Data) {
        var integers: [Data] = []
        var offset = 0
        while offset < der.count {
            let tag = der[offset]
            offset += 1
            guard offset < der.count else { break }
            var length = Int(der[offset])
            offset += 1
            if (length & 0x80) != 0 {
                let byteCount = length & 0x7F
                var len: Int = 0
                for _ in 0..<byteCount {
                    guard offset < der.count else { break }
                    len = (len << 8) + Int(der[offset])
                    offset += 1
                }
                length = len
            }
            guard offset + length <= der.count else { break }
            let content = der[offset..<offset+length]
            offset += length
            if tag == 0x02 {
                integers.append(Data(content))
            }
        }
        if integers.count >= 2 {
            let mod = AndroidTvPairingCrypto.unsignedBytes(integers[0])
            let exp = AndroidTvPairingCrypto.unsignedBytes(integers[1])
            return (mod, exp)
        }
        return (der, Data([0x01, 0x00, 0x01]))
    }

    private func sha256(_ data: Data) -> Data {
        let digest = SHA256.hash(data: data)
        return Data(digest)
    }
}
#endif
