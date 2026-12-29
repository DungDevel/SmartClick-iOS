import Foundation

public struct RokuUrlBuilder {
    public static func deviceInfoUrl(ip: String) -> URL? {
        return URL(string: "http://\(ip):8060/query/device-info")
    }

    public static func appsUrl(ip: String) -> URL? {
        return URL(string: "http://\(ip):8060/query/apps")
    }

    public static func keypressUrl(ip: String, key: String) -> URL? {
        return URL(string: "http://\(ip):8060/keypress/\(key)")
    }

    public static func launchUrl(ip: String, appId: String) -> URL? {
        return URL(string: "http://\(ip):8060/launch/\(appId)")
    }

    public static func isLocalIp(_ ip: String) -> Bool {
        let trimmed = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == "localhost" || trimmed == "127.0.0.1" {
            return true
        }
        let parts = trimmed.split(separator: ".")
        if parts.count == 4, let p0 = Int(parts[0]), let p1 = Int(parts[1]) {
            if p0 == 10 { return true }
            if p0 == 192 && p1 == 168 { return true }
            if p0 == 172 && (p1 >= 16 && p1 <= 31) { return true }
        }
        return false
    }
}
