import Foundation

public struct LgInstalledApp: Identifiable, Codable, Hashable, Sendable {
    public var id: String { appId }
    public let appId: String
    public let title: String
    public let icon: String?

    enum CodingKeys: String, CodingKey {
        case appId = "id"
        case title
        case icon
    }
}

public struct LgAppParser {
    public static func parseListAppsResponse(_ jsonString: String) -> [LgInstalledApp] {
        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = json["payload"] as? [String: Any],
              let appsArray = payload["apps"] as? [[String: Any]] else {
            return []
        }

        var results: [LgInstalledApp] = []
        for appDict in appsArray {
            guard let id = appDict["id"] as? String,
                  let title = appDict["title"] as? String else {
                continue
            }
            let icon = appDict["icon"] as? String
            results.append(LgInstalledApp(appId: id, title: title, icon: icon))
        }
        return results
    }
}
