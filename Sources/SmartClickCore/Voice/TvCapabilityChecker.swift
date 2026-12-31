import Foundation

public struct TvCapabilityChecker {
    public static func supports(protocolType: String, intent: VoiceIntent) -> Bool {
        let proto = protocolType.lowercased()
        switch intent {
        case .volumeUp, .volumeDown, .mute, .home, .channelUp, .channelDown, .back:
            return true
        case .openApp, .openAppAndSearch, .search:
            return proto == "samsung" || proto == "lg" || proto == "roku" || proto == "panasonic"
        case .openChannel:
            return proto == "samsung" || proto == "roku" || proto == "sony" || proto == "lg" || proto == "vizio" || proto == "panasonic" || proto == "philips"
        case .unknown:
            return false
        }
    }
}
