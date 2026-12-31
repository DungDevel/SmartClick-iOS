#if canImport(SwiftUI)
import SwiftUI
import UIKit
import SmartClickCore

struct RepeatPressButton<Label: View>: View {
    let command: RemoteCommand
    let isConnected: () -> Bool
    let isHapticEnabled: Bool
    let action: (RemoteCommand) async -> Void
    let label: () -> Label

    @Environment(\.scenePhase) private var scenePhase
    @State private var holdTask: Task<Void, Never>? = nil
    @State private var hasRepeated: Bool = false

    init(command: RemoteCommand, isConnected: @escaping () -> Bool, isHapticEnabled: Bool, action: @escaping (RemoteCommand) async -> Void, @ViewBuilder label: @escaping () -> Label) {
        self.command = command
        self.isConnected = isConnected
        self.isHapticEnabled = isHapticEnabled
        self.action = action
        self.label = label
    }

    var body: some View {
        Button(action: {
            if !hasRepeated {
                if isHapticEnabled {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
                Task { await action(command) }
            }
            hasRepeated = false
        }) {
            label()
        }
        .buttonStyle(PressDetectButtonStyle(onPressChanged: { pressed in
            if pressed {
                hasRepeated = false
                holdTask?.cancel()
                holdTask = Task {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    if Task.isCancelled || !isConnected() { return }

                    if isHapticEnabled {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    }
                    hasRepeated = true

                    var count = 0
                    while count < 30 {
                        if Task.isCancelled || !isConnected() { break }
                        await Task { await action(command) }.value
                        count += 1
                        if count >= 30 { break }
                        try? await Task.sleep(nanoseconds: 250_000_000)
                    }
                }
            } else {
                holdTask?.cancel()
                holdTask = nil
            }
        }))
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase != .active {
                holdTask?.cancel()
                holdTask = nil
            }
        }
        .onDisappear {
            holdTask?.cancel()
            holdTask = nil
        }
    }
}

struct PressDetectButtonStyle: ButtonStyle {
    let onPressChanged: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .onChange(of: configuration.isPressed) { _, pressed in
                onPressChanged(pressed)
            }
    }
}
#endif
