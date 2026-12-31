import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
import SmartClickCore

public final class DlnaCaster: @unchecked Sendable {
    public static let shared = DlnaCaster()

    private init() {}

    private var cachedControlUrl: String? = nil
    private var cachedTvIp: String? = nil

    public enum CastError: Error, Equatable {
        case noWifi
        case deviceNotFound
        case descriptionFailed
        case deviceRejected
        case networkError
    }

    public func castImage(mediaUrl: String, tvIp: String, brand: String, isVideo: Bool = false) async throws {
        guard getWiFiAddress() != nil else {
            ConnectionLogStore.shared.addLog("DlnaCaster: No Wi-Fi network available")
            throw CastError.noWifi
        }

        ConnectionLogStore.shared.addLog("DlnaCaster: Starting search and cast for TV at \(tvIp)")

        cachedControlUrl = nil
        let finalControlUrl = try await getOrResolveControlUrl(tvIp: tvIp, brand: brand)
        try await sendSoapCommands(controlUrl: finalControlUrl, mediaUrl: mediaUrl, isVideo: isVideo)
        ConnectionLogStore.shared.addLog("DlnaCaster: Cast successfully playing")
    }

    public func pause(tvIp: String, brand: String) async throws {
        let controlUrl = try await getOrResolveControlUrl(tvIp: tvIp, brand: brand)
        let pauseSoap = DlnaMessageBuilder.pauseSoap()
        var request = URLRequest(url: URL(string: controlUrl)!)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue(DlnaMessageBuilder.quotedSoapAction(pauseSoap.soapAction), forHTTPHeaderField: "SOAPAction")
        request.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        request.httpBody = pauseSoap.body.data(using: .utf8)

        let (_, resp) = try await URLSession.shared.data(for: request)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        ConnectionLogStore.shared.addLog("DlnaCaster: Pause HTTP \(code)")
        guard code == 200 else {
            throw CastError.deviceRejected
        }
    }

    public func resume(tvIp: String, brand: String) async throws {
        let controlUrl = try await getOrResolveControlUrl(tvIp: tvIp, brand: brand)
        let playSoap = DlnaMessageBuilder.playSoap()
        var request = URLRequest(url: URL(string: controlUrl)!)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue(DlnaMessageBuilder.quotedSoapAction(playSoap.soapAction), forHTTPHeaderField: "SOAPAction")
        request.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        request.httpBody = playSoap.body.data(using: .utf8)

        let (_, resp) = try await URLSession.shared.data(for: request)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        ConnectionLogStore.shared.addLog("DlnaCaster: Resume HTTP \(code)")
        guard code == 200 else {
            throw CastError.deviceRejected
        }
    }

    public func stop(tvIp: String, brand: String) async {
        ConnectionLogStore.shared.addLog("DlnaCaster: Sending Stop command to \(tvIp)")
        if let controlUrl = try? await getOrResolveControlUrl(tvIp: tvIp, brand: brand) {
            _ = try? await sendSoapStop(controlUrl: controlUrl)
        }
        cachedControlUrl = nil
        cachedTvIp = nil
    }

    private func getOrResolveControlUrl(tvIp: String, brand: String) async throws -> String {
        if let cached = cachedControlUrl, cachedTvIp == tvIp {
            return cached
        }
        let locationUrl = await performSsdpSearch(tvIp: tvIp, brand: brand)
        var controlUrl: String? = nil
        if let loc = locationUrl {
            controlUrl = await fetchAndParseControlUrl(locationUrl: loc, tvIp: tvIp)
        }
        if controlUrl == nil && brand.lowercased().contains("samsung") {
            let fallbackLocation = "http://\(tvIp):9197/dmr"
            controlUrl = await fetchAndParseControlUrl(locationUrl: fallbackLocation, tvIp: tvIp)
        }
        guard let finalUrl = controlUrl else {
            throw CastError.deviceNotFound
        }
        cachedControlUrl = finalUrl
        cachedTvIp = tvIp
        return finalUrl
    }

    private func performSsdpSearch(tvIp: String, brand: String) async -> String? {
        let location: String? = await withCheckedContinuation { continuation in
            DispatchQueue.global().async {
                #if os(Linux)
                let sockType = CInt(2)
                #else
                let sockType = SOCK_DGRAM
                #endif
                let sockfd = socket(AF_INET, sockType, 0)
                guard sockfd >= 0 else {
                    continuation.resume(returning: nil)
                    return
                }
                defer {
                    #if os(Linux)
                    _ = Glibc.close(sockfd)
                    #else
                    _ = Darwin.close(sockfd)
                    #endif
                }

                var tv = timeval(tv_sec: 3, tv_usec: 0)
                setsockopt(sockfd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))

                var destAddr = sockaddr_in()
                destAddr.sin_family = sa_family_t(AF_INET)
                destAddr.sin_port = in_port_t(1900).bigEndian

                var inetAddr = in_addr()
                let inetSuccess = tvIp.withCString { cstr in
                    inet_pton(AF_INET, cstr, &inetAddr)
                }
                guard inetSuccess > 0 else {
                    continuation.resume(returning: nil)
                    return
                }
                destAddr.sin_addr = inetAddr

                let searchMsg = DlnaMessageBuilder.searchMessage(tvIp: tvIp)
                let searchData = searchMsg.data(using: .utf8) ?? Data()

                _ = searchData.withUnsafeBytes { ptr in
                    withUnsafePointer(to: &destAddr) { destPtr in
                        destPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockAddrPtr in
                            sendto(sockfd, ptr.baseAddress, searchData.count, 0, sockAddrPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
                        }
                    }
                }

                let startTime = Date()
                var foundLocation: String? = nil

                while Date().timeIntervalSince(startTime) < 3.0 {
                    var srcAddr = sockaddr_in()
                    var srcLen = socklen_t(MemoryLayout<sockaddr_in>.size)
                    var buffer = [CChar](repeating: 0, count: 2048)

                    let bytesRead = withUnsafeMutablePointer(to: &srcAddr) { srcPtr in
                        srcPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockAddrPtr in
                            buffer.withUnsafeMutableBytes { bufPtr in
                                recvfrom(sockfd, bufPtr.baseAddress, bufPtr.count - 1, 0, sockAddrPtr, &srcLen)
                            }
                        }
                    }

                    if bytesRead > 0 {
                        var srcIpCStr = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                        inet_ntop(AF_INET, &srcAddr.sin_addr, &srcIpCStr, socklen_t(srcIpCStr.count))
                        let srcIp = String(cString: srcIpCStr)

                        if srcIp == tvIp {
                            let responseString = String(cString: buffer)
                            ConnectionLogStore.shared.addLog("DlnaCaster: Received SSDP response from TV \(tvIp)")
                            if let loc = DlnaDescriptionParser.parseLocationHeader(from: responseString) {
                                foundLocation = loc
                                break
                            }
                        }
                    } else {
                        let err = errno
                        if err == EAGAIN || err == EWOULDBLOCK || err == EINTR {
                            break
                        }
                    }
                }

                continuation.resume(returning: foundLocation)
            }
        }

        if let loc = location {
            return loc
        }

        if brand.lowercased().contains("samsung") {
            return "http://\(tvIp):9197/dmr"
        }

        return nil
    }

    private func fetchAndParseControlUrl(locationUrl: String, tvIp: String) async -> String? {
        guard let url = URL(string: locationUrl) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5.0
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
            ConnectionLogStore.shared.addLog("DlnaCaster: Description XML HTTP \(statusCode)")
            guard statusCode == 200, let xmlString = String(data: data, encoding: .utf8) else {
                return nil
            }
            return DlnaDescriptionParser.parseControlUrl(xml: xmlString, locationUrl: locationUrl, tvIp: tvIp)
        } catch {
            ConnectionLogStore.shared.addLog("DlnaCaster: Description XML error: \(error.localizedDescription)")
            return nil
        }
    }

    private func sendSoapCommands(controlUrl: String, mediaUrl: String, isVideo: Bool) async throws {
        guard let url = URL(string: controlUrl) else {
            throw CastError.networkError
        }

        let setUriSoap = DlnaMessageBuilder.setAVTransportUriSoap(mediaUrl: mediaUrl, isVideo: isVideo)
        var setRequest = URLRequest(url: url)
        setRequest.httpMethod = "POST"
        setRequest.timeoutInterval = 5.0
        setRequest.setValue(DlnaMessageBuilder.quotedSoapAction(setUriSoap.soapAction), forHTTPHeaderField: "SOAPAction")
        setRequest.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        setRequest.httpBody = setUriSoap.body.data(using: .utf8)

        let (_, setResp) = try await URLSession.shared.data(for: setRequest)
        let setCode = (setResp as? HTTPURLResponse)?.statusCode ?? 0
        ConnectionLogStore.shared.addLog("DlnaCaster: SetAVTransportURI HTTP \(setCode)")
        guard setCode == 200 else {
            throw CastError.deviceRejected
        }

        let playSoap = DlnaMessageBuilder.playSoap()
        var playRequest = URLRequest(url: url)
        playRequest.httpMethod = "POST"
        playRequest.timeoutInterval = 5.0
        playRequest.setValue(DlnaMessageBuilder.quotedSoapAction(playSoap.soapAction), forHTTPHeaderField: "SOAPAction")
        playRequest.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        playRequest.httpBody = playSoap.body.data(using: .utf8)

        let (_, playResp) = try await URLSession.shared.data(for: playRequest)
        let playCode = (playResp as? HTTPURLResponse)?.statusCode ?? 0
        ConnectionLogStore.shared.addLog("DlnaCaster: Play HTTP \(playCode)")
        guard playCode == 200 else {
            throw CastError.deviceRejected
        }
    }

    private func sendSoapStop(controlUrl: String) async throws {
        guard let url = URL(string: controlUrl) else { return }
        let stopSoap = DlnaMessageBuilder.stopSoap()
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 5.0
        request.setValue(DlnaMessageBuilder.quotedSoapAction(stopSoap.soapAction), forHTTPHeaderField: "SOAPAction")
        request.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        request.httpBody = stopSoap.body.data(using: .utf8)

        let (_, resp) = try await URLSession.shared.data(for: request)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        ConnectionLogStore.shared.addLog("DlnaCaster: Stop HTTP \(code)")
    }

    private func getWiFiAddress() -> String? {
        var address: String?
        var ifaddrsPtr: UnsafeMutablePointer<ifaddrs>? = nil
        guard getifaddrs(&ifaddrsPtr) == 0 else { return nil }
        var ptr = ifaddrsPtr
        while ptr != nil {
            defer { ptr = ptr?.pointee.ifa_next }
            guard let interface = ptr?.pointee, let addr = interface.ifa_addr else { continue }
            let addrFamily = addr.pointee.sa_family
            if addrFamily == UInt8(AF_INET) {
                let name = String(cString: interface.ifa_name)
                #if os(Linux)
                let validName = (name == "en0" || name.hasPrefix("eth") || name.hasPrefix("enp"))
                #else
                let validName = (name == "en0")
                #endif
                if validName {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    var addrCopy = addr.pointee
                    getnameinfo(&addrCopy, socklen_t(MemoryLayout<sockaddr_in>.size), &hostname, socklen_t(hostname.count), nil, socklen_t(0), NI_NUMERICHOST)
                    address = String(cString: hostname)
                    break
                }
            }
        }
        freeifaddrs(ifaddrsPtr)
        return address
    }
}
