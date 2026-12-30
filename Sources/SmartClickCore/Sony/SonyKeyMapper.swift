import Foundation

public struct SonyKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> String? {
        switch command {
        case .power:
            return "AAAAAQAAAAEAAAAuAw=="
        case .volumeUp:
            return "AAAAAQAAAAEAAAASAw=="
        case .volumeDown:
            return "AAAAAQAAAAEAAAATAw=="
        case .mute, .muteOn, .muteOff:
            return "AAAAAQAAAAEAAAAUAw=="
        case .channelUp:
            return "AAAAAQAAAAEAAAAQAw=="
        case .channelDown:
            return "AAAAAQAAAAEAAAARAw=="
        case .dPadUp:
            return "AAAAAQAAAAEAAAB0Aw=="
        case .dPadDown:
            return "AAAAAQAAAAEAAAB1Aw=="
        case .dPadLeft:
            return "AAAAAQAAAAEAAAA0Aw=="
        case .dPadRight:
            return "AAAAAQAAAAEAAAAzAw=="
        case .ok, .enter:
            return "AAAAAQAAAAEAAABlAw=="
        case .back:
            return "AAAAAQAAAAEAAAjDAw=="
        case .home:
            return "AAAAAQAAAAEAAABgAw=="
        case .menu:
            return "AAAAAQAAAAEAAAAwAw=="
        case .numpad(let digit):
            switch digit {
            case 0: return "AAAAAQAAAAEAAAAJAw=="
            case 1: return "AAAAAQAAAAEAAAABAw=="
            case 2: return "AAAAAQAAAAEAAAACAw=="
            case 3: return "AAAAAQAAAAEAAAADAw=="
            case 4: return "AAAAAQAAAAEAAAAEAw=="
            case 5: return "AAAAAQAAAAEAAAAKAw=="
            case 6: return "AAAAAQAAAAEAAAAFAw=="
            case 7: return "AAAAAQAAAAEAAAAGAw=="
            case 8: return "AAAAAQAAAAEAAAAHAw=="
            case 9: return "AAAAAQAAAAEAAAAIAw=="
            default: return nil
            }
        default:
            return nil
        }
    }
}
