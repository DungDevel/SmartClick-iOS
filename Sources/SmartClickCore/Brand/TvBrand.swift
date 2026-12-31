import Foundation

public enum TvBrand: String, CaseIterable, Sendable {
    case samsung
    case lg
    case roku
    case sony
    case vizio
    case androidtv
    case panasonic
    case philips

    public var displayName: String {
        switch self {
        case .samsung:
            return "Samsung Tizen"
        case .lg:
            return "LG webOS"
        case .roku:
            return "Roku"
        case .sony:
            return "Sony Bravia"
        case .vizio:
            return "Vizio SmartCast"
        case .androidtv:
            return "Android TV"
        case .panasonic:
            return "Panasonic Viera"
        case .philips:
            return "Philips JointSpace"
        }
    }

    public func supports(_ command: RemoteCommand) -> Bool {
        switch self {
        case .samsung:
            return SamsungKeyMapper.mapCommand(command) != nil
        case .lg:
            let m = LgKeyMapper.mapCommand(command)
            return m.uri != nil || m.pointerKey != nil || m.rawPayload != nil
        case .roku:
            return RokuKeyMapper.mapCommand(command) != nil
        case .sony:
            return SonyKeyMapper.mapCommand(command) != nil
        case .vizio:
            return VizioKeyMapper.mapCommand(command) != nil
        case .androidtv:
            return AndroidTvKeyMapper.mapCommand(command) != nil
        case .panasonic:
            return PanasonicKeyMapper.mapCommand(command) != nil
        case .philips:
            return PhilipsKeyMapper.mapCommand(command) != nil
        }
    }
}
