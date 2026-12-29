import Foundation

public struct TvCapabilityChecker {
    public static func supports(protocolType: String, intent: VoiceIntent) -> Bool {
        let proto = protocolType.lowercased()
        switch intent {
        case .volumeUp, .volumeDown, .mute, .home, .channelUp, .channelDown:
            return true
        case .openApp:
            return proto == "lg" || proto == "roku"
        case .openAppAndSearch, .search:
            return proto == "lg" || proto == "roku"
        case .unknown:
            return false
        }
    }
}
