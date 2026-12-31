import Foundation

public struct PhilipsKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> String? {
        switch command {
        case .power:
            return "Standby"
        case .volumeUp:
            return "VolumeUp"
        case .volumeDown:
            return "VolumeDown"
        case .mute, .muteOn, .muteOff:
            return "Mute"
        case .channelUp:
            return "ChannelStepUp"
        case .channelDown:
            return "ChannelStepDown"
        case .dPadUp:
            return "CursorUp"
        case .dPadDown:
            return "CursorDown"
        case .dPadLeft:
            return "CursorLeft"
        case .dPadRight:
            return "CursorRight"
        case .ok, .enter:
            return "Confirm"
        case .back:
            return "Back"
        case .home:
            return "Home"
        case .menu:
            return "Options"
        case .numpad(let digit):
            guard digit >= 0 && digit <= 9 else { return nil }
            return "Digit\(digit)"
        case .play:
            return "PlayPause"
        case .pause:
            return "Pause"
        case .rewind:
            return "Rewind"
        case .fastForward:
            return "FastForward"
        case .input:
            return "Source"
        default:
            return nil
        }
    }
}
