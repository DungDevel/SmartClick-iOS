import Foundation

public struct SamsungKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> String? {
        switch command {
        case .power:
            return "KEY_POWER"
        case .volumeUp:
            return "KEY_VOLUP"
        case .volumeDown:
            return "KEY_VOLDOWN"
        case .mute, .muteOn, .muteOff:
            return "KEY_MUTE"
        case .channelUp:
            return "KEY_CHUP"
        case .channelDown:
            return "KEY_CHDOWN"
        case .dPadUp:
            return "KEY_UP"
        case .dPadDown:
            return "KEY_DOWN"
        case .dPadLeft:
            return "KEY_LEFT"
        case .dPadRight:
            return "KEY_RIGHT"
        case .ok:
            return "KEY_ENTER"
        case .back:
            return "KEY_RETURN"
        case .home:
            return "KEY_HOME"
        case .menu:
            return "KEY_MENU"
        case .numpad(let digit):
            return "KEY_\(digit)"
        case .openSearchUi:
            return "KEY_SEARCH"
        case .favorites:
            return "KEY_FAVCH"
        case .play:
            return "KEY_PLAY"
        case .pause:
            return "KEY_PAUSE"
        case .rewind:
            return "KEY_REWIND"
        case .fastForward:
            return "KEY_FF"
        case .input:
            return "KEY_SOURCE"
        default:
            return nil
        }
    }
}
