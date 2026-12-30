import Foundation

@MainActor
public final class PressHoldRepeater {
    private var repeatTask: Task<Void, Never>? = nil
    private var sleepAction: (UInt64) async -> Void

    public init(sleepAction: @escaping (UInt64) async -> Void = { ns in try? await Task.sleep(nanoseconds: ns) }) {
        self.sleepAction = sleepAction
    }

    nonisolated public static func isRepeatable(_ command: RemoteCommand) -> Bool {
        switch command {
        case .dPadUp, .dPadDown, .dPadLeft, .dPadRight, .volumeUp, .volumeDown, .channelUp, .channelDown:
            return true
        default:
            return false
        }
    }

    public func startPress(
        command: RemoteCommand,
        isSupportedCheck: @escaping () -> Bool,
        executeCommand: @escaping () async -> Void,
        onRepeatStart: @escaping () -> Void
    ) {
        cancel()
        guard Self.isRepeatable(command) else {
            Task { await executeCommand() }
            return
        }

        repeatTask = Task {
            await executeCommand()

            await sleepAction(500_000_000)
            if Task.isCancelled || !isSupportedCheck() { return }

            onRepeatStart()

            var count = 0
            while count < 30 {
                if Task.isCancelled || !isSupportedCheck() { break }
                await executeCommand()
                count += 1
                if count >= 30 { break }
                await sleepAction(250_000_000)
            }
        }
    }

    public func cancel() {
        repeatTask?.cancel()
        repeatTask = nil
    }
}
