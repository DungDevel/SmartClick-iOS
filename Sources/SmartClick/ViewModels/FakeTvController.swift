import Foundation
import Combine

@MainActor
public class FakeTvController: ObservableObject {
    @Published public var currentDevice: TvDevice = TvDevice.mock
    @Published public var inputMode: RemoteInputMode = .dpad
    @Published public var volume: Int = 20
    @Published public var isMuted: Bool = false
    @Published public var powerState: Bool = true
    @Published public var lastCommand: String = "None"
    @Published public var feedbackMessage: String? = nil

    public init() {}

    public func sendCommand(_ command: String) {
        lastCommand = command
        feedbackMessage = "Sent: \(command)"

        // Auto clear feedback after 2 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            if self?.lastCommand == command {
                self?.feedbackMessage = nil
            }
        }
    }

    public func toggleMute() {
        isMuted.toggle()
        sendCommand(isMuted ? "Mute On" : "Mute Off")
    }

    public func adjustVolume(delta: Int) {
        volume = max(0, min(100, volume + delta))
        sendCommand("Volume \(volume)")
    }
}
