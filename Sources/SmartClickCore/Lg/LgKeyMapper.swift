import Foundation

public struct LgKeyMapper {
    public static func mapCommand(_ command: RemoteCommand) -> (uri: String?, pointerKey: String?, rawPayload: String?) {
        switch command {
        case .volumeUp:
            return ("ssap://audio/volumeUp", nil, nil)
        case .volumeDown:
            return ("ssap://audio/volumeDown", nil, nil)
        case .power:
            return ("ssap://system/turnOff", nil, nil)
        case .home:
            return ("ssap://com.webos.applicationManager/launch?id=com.webos.app.home", nil, nil)
        case .channelUp:
            return ("ssap://tv/channelUp", nil, nil)
        case .channelDown:
            return ("ssap://tv/channelDown", nil, nil)
        case .dPadUp:
            return (nil, "UP", nil)
        case .dPadDown:
            return (nil, "DOWN", nil)
        case .dPadLeft:
            return (nil, "LEFT", nil)
        case .dPadRight:
            return (nil, "RIGHT", nil)
        case .ok:
            return (nil, "ENTER", nil)
        case .back:
            return (nil, "BACK", nil)
        case .menu:
            return (nil, "HOME", nil)
        case .favorites:
            return (nil, "FAVORITES", nil)
        case .play:
            return ("ssap://media.controls/play", nil, nil)
        case .pause:
            return ("ssap://media.controls/pause", nil, nil)
        case .rewind:
            return ("ssap://media.controls/rewind", nil, nil)
        case .fastForward:
            return ("ssap://media.controls/fastForward", nil, nil)
        case .input:
            return (nil, nil, nil)
        case .numpad(let digit):
            guard digit >= 0 && digit <= 9 else { return (nil, nil, nil) }
            return (nil, "\(digit)", nil)
        default:
            return (nil, nil, nil)
        }
    }
}
