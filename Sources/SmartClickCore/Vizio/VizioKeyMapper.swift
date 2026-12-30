import Foundation

public struct VizioKeyMapper {
    public struct VizioKey: Equatable, Sendable {
        public let codeset: Int
        public let code: Int

        public init(codeset: Int, code: Int) {
            self.codeset = codeset
            self.code = code
        }
    }

    public static func mapCommand(_ command: RemoteCommand) -> VizioKey? {
        switch command {
        case .volumeDown:
            return VizioKey(codeset: 5, code: 0)
        case .volumeUp:
            return VizioKey(codeset: 5, code: 1)
        case .muteOff:
            return VizioKey(codeset: 5, code: 2)
        case .muteOn:
            return VizioKey(codeset: 5, code: 3)
        case .mute:
            return VizioKey(codeset: 5, code: 4)
        case .channelDown:
            return VizioKey(codeset: 8, code: 0)
        case .channelUp:
            return VizioKey(codeset: 8, code: 1)
        case .power:
            return VizioKey(codeset: 11, code: 2)
        case .dPadDown:
            return VizioKey(codeset: 3, code: 0)
        case .dPadLeft:
            return VizioKey(codeset: 3, code: 1)
        case .ok, .enter:
            return VizioKey(codeset: 3, code: 2)
        case .dPadRight:
            return VizioKey(codeset: 3, code: 7)
        case .dPadUp:
            return VizioKey(codeset: 3, code: 8)
        case .back:
            return VizioKey(codeset: 4, code: 0)
        case .home:
            return VizioKey(codeset: 4, code: 3)
        case .menu:
            return VizioKey(codeset: 4, code: 8)
        case .numpad(let digit):
            guard digit >= 0 && digit <= 9 else { return nil }
            return VizioKey(codeset: 0, code: 48 + digit)
        default:
            return nil
        }
    }
}
