import Foundation
#if canImport(Network)
import Network
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

public struct DiscoveredTv: Identifiable, Equatable, Sendable {
    public var id: String { ip }
    public let name: String
    public let brand: String
    public let protocolType: String
    public let ip: String

    public init(name: String, brand: String, protocolType: String, ip: String) {
        self.name = name
        self.brand = brand
        self.protocolType = protocolType
        self.ip = ip
    }
}

public struct SonyDiscoveryInfo: Equatable, Sendable {
    public let isTv: Bool
    public let modelName: String

    public init(isTv: Bool, modelName: String) {
        self.isTv = isTv
        self.modelName = modelName
    }
}

public struct TvDiscoveryEngine {
    public static let brandPriority: [String: Int] = [
        "samsung": 1,
        "roku": 2,
        "sony": 3,
        "vizio": 4,
        "androidtv": 5,
        "lg": 6,
        "panasonic": 7,
        "philips": 8
    ]

    public static func selectBestTv(from candidates: [DiscoveredTv]) -> DiscoveredTv? {
        return candidates.min { a, b in
            let pA = brandPriority[a.protocolType.lowercased()] ?? 99
            let pB = brandPriority[b.protocolType.lowercased()] ?? 99
            return pA < pB
        }
    }

    public static func parseSonySystemResponse(_ data: Data) -> SonyDiscoveryInfo {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["error"] == nil,
              let result = json["result"] as? [[Any]],
              let firstGroup = result.first,
              let infoDict = firstGroup.first as? [String: Any] else {
            return SonyDiscoveryInfo(isTv: false, modelName: "Sony Bravia TV")
        }
        let category = (infoDict["productCategory"] as? String ?? infoDict["productcategory"] as? String ?? "").lowercased()
        let model = infoDict["modelName"] as? String ?? infoDict["modelname"] as? String ?? "Sony Bravia TV"
        let isTv = (category == "tv")
        return SonyDiscoveryInfo(isTv: isTv, modelName: model)
    }

    public static func getEn0IpAddress() -> String? {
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
                let validName = (name == "en0" || name.hasPrefix("eth") || name.hasPrefix("enp") || name.hasPrefix("wlan") || name.hasPrefix("wlp"))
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

    public static func generateSubnetIps(from ip: String) -> [String] {
        let parts = ip.split(separator: ".")
        guard parts.count == 4 else { return [] }
        let prefix = "\(parts[0]).\(parts[1]).\(parts[2])."
        var ips: [String] = []
        for i in 1...254 {
            ips.append(prefix + "\(i)")
        }
        return ips
    }
}
