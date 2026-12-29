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

public struct TvDiscoveryEngine {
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
                let validName = (name == "en0" || name.hasPrefix("en") || name.hasPrefix("bridge"))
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
