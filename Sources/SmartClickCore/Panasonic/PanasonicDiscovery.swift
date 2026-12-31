import Foundation

public enum PanasonicTvType: Equatable, Sendable {
    case unencrypted
    case encrypted
    case notPanasonic
}

public struct PanasonicDiscovery {
    public static func parseSddXml(_ xmlString: String) -> PanasonicTvType {
        let hasSendKey = xmlString.contains("X_SendKey")
        let hasEncrypt = xmlString.contains("X_GetEncryptSessionId")

        if hasSendKey && hasEncrypt {
            return .encrypted
        } else if hasSendKey {
            return .unencrypted
        } else {
            return .notPanasonic
        }
    }
}
