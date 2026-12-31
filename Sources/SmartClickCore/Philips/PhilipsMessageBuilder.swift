import Foundation

public struct PhilipsMessageBuilder {
    public static func inputKeyUrl(ip: String) -> URL? {
        return URL(string: "http://\(ip):1925/1/input/key")
    }

    public static func systemUrl(ip: String) -> URL? {
        return URL(string: "http://\(ip):1925/1/system")
    }

    public static func inputKeyBody(key: String) -> Data? {
        let dict: [String: Any] = ["key": key]
        return try? JSONSerialization.data(withJSONObject: dict)
    }
}
