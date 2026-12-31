import Foundation

public struct VizioAppCatalog {
    public static func mapAppId(_ appId: String) -> (appId: String, nameSpace: Int)? {
        switch appId.lowercased() {
        case "app:netflix", "netflix":
            return ("1", 3)
        case "app:youtube", "youtube":
            return ("1", 5)
        case "app:prime_video", "prime_video", "primevideo":
            return ("4", 2)
        case "app:hulu", "hulu":
            return ("3", 2)
        case "app:disney_plus", "disney_plus", "disneyplus":
            return ("75", 2)
        case "app:apple_tv", "appletv", "apple_tv":
            return ("4", 3)
        case "app:hbo_max", "hbomax", "hbo_max":
            return ("128", 2)
        default:
            return nil
        }
    }

    public static func launchAppBody(appId: String, nameSpace: Int) -> Data? {
        let dict: [String: Any] = [
            "VALUE": [
                "APP_ID": appId,
                "NAME_SPACE": nameSpace,
                "MESSAGE": NSNull()
            ]
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    public static func launchAppBody(forAppId appId: String) -> Data? {
        guard let mapped = mapAppId(appId) else { return nil }
        return launchAppBody(appId: mapped.appId, nameSpace: mapped.nameSpace)
    }
}
