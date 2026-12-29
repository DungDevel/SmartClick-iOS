import Foundation

public struct RokuInstalledApp: Identifiable, Codable, Hashable, Sendable {
    public var id: String { appId }
    public let appId: String
    public let name: String

    public init(appId: String, name: String) {
        self.appId = appId
        self.name = name
    }
}

public struct RokuXmlParser {
    public static func parseDeviceInfoName(_ xml: String) -> String? {
        if let start = xml.range(of: "<user-device-name>"), let end = xml.range(of: "</user-device-name>") {
            let name = String(xml[start.upperBound..<end.lowerBound])
            if !name.isEmpty { return name }
        }
        if let start = xml.range(of: "<model-name>"), let end = xml.range(of: "</model-name>") {
            let name = String(xml[start.upperBound..<end.lowerBound])
            if !name.isEmpty { return name }
        }
        return nil
    }

    public static func parseApps(_ xml: String) -> [RokuInstalledApp] {
        var results: [RokuInstalledApp] = []
        let parts = xml.components(separatedBy: "<app ")
        for part in parts.dropFirst() {
            guard let idRange = part.range(of: "id=\""),
                  let endIdRange = part[idRange.upperBound...].range(of: "\""),
                  let closeTagRange = part.range(of: ">"),
                  let endAppRange = part.range(of: "</app>") else {
                continue
            }
            let appId = String(part[idRange.upperBound..<endIdRange.lowerBound])
            let nameStart = closeTagRange.upperBound
            let nameEnd = endAppRange.lowerBound
            if nameStart <= nameEnd {
                let name = String(part[nameStart..<nameEnd]).trimmingCharacters(in: .whitespacesAndNewlines)
                results.append(RokuInstalledApp(appId: appId, name: name))
            }
        }
        return results
    }
}
