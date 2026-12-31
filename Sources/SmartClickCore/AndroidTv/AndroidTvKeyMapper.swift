import Foundation

public struct AndroidTvKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> Int32? {
        switch command {
        case .power:
            return 26 // KEYCODE_POWER
        case .volumeUp:
            return 24 // KEYCODE_VOLUME_UP
        case .volumeDown:
            return 25 // KEYCODE_VOLUME_DOWN
        case .mute, .muteOn, .muteOff:
            return 164 // KEYCODE_VOLUME_MUTE
        case .channelUp:
            return 166 // KEYCODE_CHANNEL_UP
        case .channelDown:
            return 167 // KEYCODE_CHANNEL_DOWN
        case .dPadUp:
            return 19 // KEYCODE_DPAD_UP
        case .dPadDown:
            return 20 // KEYCODE_DPAD_DOWN
        case .dPadLeft:
            return 21 // KEYCODE_DPAD_LEFT
        case .dPadRight:
            return 22 // KEYCODE_DPAD_RIGHT
        case .ok, .enter:
            return 23 // KEYCODE_DPAD_CENTER
        case .back:
            return 4 // KEYCODE_BACK
        case .home:
            return 3 // KEYCODE_HOME
        case .menu:
            return 82 // KEYCODE_MENU
        case .play:
            return 126 // KEYCODE_MEDIA_PLAY
        case .pause:
            return 127 // KEYCODE_MEDIA_PAUSE
        case .rewind:
            return 89 // KEYCODE_MEDIA_REWIND
        case .fastForward:
            return 90 // KEYCODE_MEDIA_FAST_FORWARD
        case .input:
            return 178 // KEYCODE_TV_INPUT
        case .numpad(let digit):
            guard digit >= 0 && digit <= 9 else { return nil }
            return Int32(7 + digit) // KEYCODE_0 = 7, KEYCODE_1 = 8, ..., KEYCODE_9 = 16
        default:
            return nil
        }
    }
}
