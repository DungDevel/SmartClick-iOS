import Foundation

public struct SonyAppInfo: Equatable, Sendable {
    public let title: String
    public let uri: String
    public let icon: String

    public init(title: String, uri: String, icon: String) {
        self.title = title
        self.uri = uri
        self.icon = icon
    }
}

public struct SonyAppMessageBuilder {
    public static func buildGetApplicationListRequest() -> String {
        let dict: [String: Any] = [
            "method": "getApplicationList",
            "id": 60,
            "params": [],
            "version": "1.0"
        ]
        if let data = try? JSONSerialization.data(withJSONObject: dict),
           let str = String(data: data, encoding: .utf8) {
            return str
        }
        return "{\"method\":\"getApplicationList\",\"id\":60,\"params\":[],\"version\":\"1.0\"}"
    }

    public static func buildSetActiveAppRequest(uri: String) -> String? {
        let dict: [String: Any] = [
            "method": "setActiveApp",
            "id": 601,
            "params": [["uri": uri]],
            "version": "1.0"
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: dict),
              let str = String(data: data, encoding: .utf8) else {
            return nil
        }
        return str
    }

    public static func parseApplicationList(jsonString: String) -> [SonyAppInfo] {
        guard let data = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }

        if json["error"] != nil {
            return []
        }

        guard let result = json["result"] as? [[Any]],
              let list = result.first as? [[String: Any]] else {
            return []
        }

        var apps: [SonyAppInfo] = []
        for dict in list {
            guard let title = dict["title"] as? String,
                  let uri = dict["uri"] as? String else {
                continue
            }
            let icon = dict["icon"] as? String ?? ""
            apps.append(SonyAppInfo(title: title, uri: uri, icon: icon))
        }
        return apps
    }

    public static func normalizeName(_ name: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "+"))
        return String(name.lowercased().unicodeScalars.filter { allowed.contains($0) })
    }

    public static func matchApp(apps: [SonyAppInfo], targetName: String) -> SonyAppInfo? {
        let targetNorm = normalizeName(targetName)
        guard !targetNorm.isEmpty else { return nil }

        for app in apps {
            let appNorm = normalizeName(app.title)
            if appNorm == targetNorm {
                return app
            }
        }
        return nil
    }
}
