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
        return TvIpValidator.isValidLocalIp(ip)
    }
}
