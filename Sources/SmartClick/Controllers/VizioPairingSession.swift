#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore
import Security
import CryptoKit

@MainActor
public class VizioPairingSession: NSObject, ObservableObject, URLSessionDelegate {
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

    private var currentIp: String = ""
    private var activePort: Int = 7345
    private var pairingReqToken: Int? = nil
    private var challengeType: Int? = nil
    private lazy var urlSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10.0
        config.timeoutIntervalForResource = 10.0
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    public override init() {
        super.init()
    }

    public func startPairing(ipAddress: String) {
        guard RokuUrlBuilder.isLocalIp(ipAddress) else {
            pairingState = .failed("Invalid local IP address")
            feedbackMessage = "Invalid local IP address"
            return
        }
        self.currentIp = ipAddress
        pairingState = .connecting
        feedbackMessage = "Connecting to Vizio TV at \(ipAddress)..."

        Task {
            let ports = [7345, 9000]
            var success = false
            for port in ports {
                if await requestStartPairing(ip: ipAddress, port: port) {
                    self.activePort = port
                    success = true
                    break
                }
            }
            if success {
                pairingState = .waitingForPin
                feedbackMessage = "Enter PIN shown on TV"
            } else {
                pairingState = .failed("Pairing start failed")
                feedbackMessage = "Failed to start pairing"
            }
        }
    }

    private func requestStartPairing(ip: String, port: Int) async -> Bool {
        guard let url = URL(string: "https://\(ip):\(port)/pairing/start") else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 10.0
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = VizioMessageBuilder.startPairingBody()

        do {
            let (data, response) = try await urlSession.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let status = json["STATUS"] as? [String: Any],
                  (status["RESULT"] as? String)?.lowercased() == "success",
                  let item = json["ITEM"] as? [String: Any],
                  let token = item["PAIRING_REQ_TOKEN"] as? Int,
                  let chType = item["CHALLENGE_TYPE"] as? Int else {
                return false
            }
            self.pairingReqToken = token
            self.challengeType = chType
            return true
        } catch {
            return false
        }
    }

    public func providePin(_ pin: String) {
        let trimmed = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let token = pairingReqToken, let chType = challengeType else {
            pairingState = .failed("Invalid PIN or state")
            feedbackMessage = "Invalid PIN or state"
            return
        }

        pairingState = .pairing
        feedbackMessage = "Pairing with TV..."

        Task {
            guard let url = URL(string: "https://\(currentIp):\(activePort)/pairing/pair") else {
                pairingState = .failed("Invalid URL")
                return
            }
            var request = URLRequest(url: url)
            request.httpMethod = "PUT"
            request.timeoutInterval = 10.0
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = VizioMessageBuilder.pairBody(challengeType: chType, pin: trimmed, pairingReqToken: token)

            do {
                let (data, response) = try await urlSession.data(for: request)
                guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let status = json["STATUS"] as? [String: Any],
                      (status["RESULT"] as? String)?.lowercased() == "success",
                      let items = json["ITEMS"] as? [[String: Any]],
                      let item = items.first,
                      let authToken = item["AUTH_TOKEN"] as? String else {
                    pairingState = .failed("Pairing failed (Wrong PIN?)")
                    feedbackMessage = "Pairing failed"
                    return
                }

                KeychainHelper.shared.save(key: "vizio_auth_token_\(currentIp)", value: authToken)
                KeychainHelper.shared.save(key: "vizio_auth_token", value: authToken)
                let store = TvDeviceStore.shared
                if let old = store.devices.first(where: { $0.ipAddress == currentIp }) {
                    _ = try? store.removeDevice(id: old.id)
                }
                do {
                    try store.addDevice(SavedTvDevice(name: "Vizio TV", ipAddress: currentIp, protocolType: "vizio", isActive: true))
                } catch {
                    pairingState = .failed("Free plan: remove the old TV first")
                    return
                }
                pairingState = .success
                feedbackMessage = "Pairing successful!"
            } catch {
                pairingState = .failed(error.localizedDescription)
                feedbackMessage = "Pairing error: \(error.localizedDescription)"
            }
        }
    }

    public func cancel() {
        if pairingReqToken != nil {
            Task {
                guard let url = URL(string: "https://\(currentIp):\(activePort)/pairing/cancel") else { return }
                var request = URLRequest(url: url)
                request.httpMethod = "PUT"
                request.timeoutInterval = 5.0
                request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                request.httpBody = VizioMessageBuilder.cancelPairingBody(challengeType: challengeType ?? 1, pairingReqToken: pairingReqToken ?? 0)
                _ = try? await urlSession.data(for: request)
            }
        }
        pairingState = .idle
        feedbackMessage = "Cancelled"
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
