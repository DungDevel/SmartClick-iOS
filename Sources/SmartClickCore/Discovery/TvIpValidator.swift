import Foundation

public struct TvIpValidator {
    public static func isValidLocalIp(_ ip: String) -> Bool {
        let trimmed = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed == "localhost" || trimmed == "127.0.0.1" {
            return true
        }
        let parts = trimmed.split(separator: ".")
        guard parts.count == 4 else { return false }
        var octets: [Int] = []
        for part in parts {
            guard let num = Int(part), num >= 0 && num <= 255 else { return false }
            octets.append(num)
        }
        let p0 = octets[0]
        let p1 = octets[1]

        // 10.x.x.x
        if p0 == 10 { return true }
        // 172.16.x.x - 172.31.x.x
        if p0 == 172 && p1 >= 16 && p1 <= 31 { return true }
        // 192.168.x.x
        if p0 == 192 && p1 == 168 { return true }

        return false
    }
}
