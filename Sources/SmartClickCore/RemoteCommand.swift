import Foundation

public enum RemoteCommand: Hashable, Sendable {
    case power
    case volumeUp
    case volumeDown
    case mute
    case muteOn
    case muteOff
    case channelUp
    case channelDown
    case dPadUp
    case dPadDown
    case dPadLeft
    case dPadRight
    case ok
    case back
    case home
    case menu
    case numpad(Int)
    case openSearchUi
    case favorites
    case delete
    case screenshot
    case config
    case text(String)
    case backspace
    case enter
    case play
    case pause
    case rewind
    case fastForward
    case input
    case unknown(String)
}
