import Foundation

public struct PanasonicAppCatalog {
    public static func mapAppId(_ appId: String) -> String? {
        switch appId.lowercased() {
        case "app:netflix", "netflix":
            return "0010000200000001"
        case "app:youtube", "youtube":
            return "0070000200180001"
        case "app:prime_video", "prime_video", "primevideo":
            return "0010000100180001"
        case "app:browser", "browser":
            return "0077777700160002"
        default:
            return nil
        }
    }
}
