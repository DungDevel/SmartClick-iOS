import Foundation

public struct PanasonicKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> String? {
        let keyStr: String?
        switch command {
        case .power:
            keyStr = "POWER"
        case .volumeUp:
            keyStr = "VOLUP"
        case .volumeDown:
            keyStr = "VOLDOWN"
        case .mute, .muteOn, .muteOff:
            keyStr = "MUTE"
        case .channelUp:
            keyStr = "CH_UP"
        case .channelDown:
            keyStr = "CH_DOWN"
        case .dPadUp:
            keyStr = "UP"
        case .dPadDown:
            keyStr = "DOWN"
        case .dPadLeft:
            keyStr = "LEFT"
        case .dPadRight:
            keyStr = "RIGHT"
        case .ok, .enter:
            keyStr = "ENTER"
        case .back:
            keyStr = "RETURN"
        case .home:
            keyStr = "HOME"
        case .menu:
            keyStr = "MENU"
        case .numpad(let digit):
            guard digit >= 0 && digit <= 9 else { return nil }
            keyStr = "D\(digit)"
        case .play:
            keyStr = "PLAY"
        case .pause:
            keyStr = "PAUSE"
        case .rewind:
            keyStr = "REW"
        case .fastForward:
            keyStr = "FF"
        case .input:
            keyStr = "CHG_INPUT"
        default:
            return nil
        }
        guard let x = keyStr else { return nil }
        return "NRC_\(x)-ONOFF"
    }
}
