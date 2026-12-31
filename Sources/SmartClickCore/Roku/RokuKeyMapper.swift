import Foundation

public struct RokuKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> String? {
        switch command {
        case .power:
            return "Power"
        case .volumeUp:
            return "VolumeUp"
        case .volumeDown:
            return "VolumeDown"
        case .mute, .muteOn, .muteOff:
            return "VolumeMute"
        case .channelUp:
            return "ChannelUp"
        case .channelDown:
            return "ChannelDown"
        case .dPadUp:
            return "Up"
        case .dPadDown:
            return "Down"
        case .dPadLeft:
            return "Left"
        case .dPadRight:
            return "Right"
        case .ok, .enter:
            return "Select"
        case .back:
            return "Back"
        case .home:
            return "Home"
        case .menu:
            return "Info"
        case .numpad(let digit):
            return "Lit_\(digit)"
        case .backspace, .delete:
            return "Backspace"
        case .play, .pause:
            return "Play"
        case .rewind:
            return "Rev"
        case .fastForward:
            return "Fwd"
        case .input:
            return "InputTuner"
        default:
            return nil
        }
    }
}
