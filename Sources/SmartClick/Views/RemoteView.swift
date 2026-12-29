import SwiftUI

struct RemoteView: View {
    @ObservedObject var controller: FakeTvController

    var body: some View {
        VStack(spacing: 16) {
            // Connected Device Status Banner
            HStack {
                Circle()
                    .fill(controller.powerState ? Color.green : Color.gray)
                    .frame(width: 10, height: 10)
                Text("\(controller.currentDevice.name) · Connected")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                Button(action: {
                    controller.powerState.toggle()
                    controller.sendCommand(controller.powerState ? "Power On" : "Power Off")
                }) {
                    Image(systemName: "power")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(controller.powerState ? .red : .secondary)
                        .padding(8)
                        .background(Color.secondary.opacity(0.15))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)

            // Mode Selector Segmented Control
            Picker("Input Mode", selection: $controller.inputMode) {
                ForEach(RemoteInputMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.horizontal)

            // Feedback Toast if any
            if let msg = controller.feedbackMessage {
                Text(msg)
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.accentColor.opacity(0.2))
                    .cornerRadius(8)
                    .transition(.opacity)
            }

            // Remote Content based on Mode
            ScrollView {
                VStack(spacing: 24) {
                    switch controller.inputMode {
                    case .dpad:
                        dpadContent
                    case .touchpad:
                        touchpadContent
                    case .numpad:
                        numpadContent
                    }

                    // Extra Utility Buttons (Delete, Shot, Config, Voice Search)
                    utilityButtonsGrid
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle("Remote")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - D-Pad Mode Content
    private var dpadContent: some View {
        VStack(spacing: 20) {
            // D-Pad Ring
            ZStack {
                Circle()
                    .fill(Color.secondary.opacity(0.1))
                    .frame(width: 220, height: 220)

                // Up
                Button(action: { controller.sendCommand("Up") }) {
                    Image(systemName: "chevron.up")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 110, y: 35)

                // Down
                Button(action: { controller.sendCommand("Down") }) {
                    Image(systemName: "chevron.down")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 110, y: 185)

                // Left
                Button(action: { controller.sendCommand("Left") }) {
                    Image(systemName: "chevron.left")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 35, y: 110)

                // Right
                Button(action: { controller.sendCommand("Right") }) {
                    Image(systemName: "chevron.right")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 185, y: 110)

                // OK Center Button
                Button(action: { controller.sendCommand("OK") }) {
                    Text("OK")
                        .font(.headline.bold())
                        .foregroundColor(.white)
                        .frame(width: 80, height: 80)
                        .background(Color.accentColor)
                        .clipShape(Circle())
                        .shadow(radius: 4)
                }
                .position(x: 110, y: 110)
            }
            .frame(width: 220, height: 220)

            // Primary control buttons (Back, Home, Menu)
            HStack(spacing: 30) {
                remoteButton(icon: "arrow.uturn.backward", title: "Back") {
                    controller.sendCommand("Back")
                }
                remoteButton(icon: "house.fill", title: "Home") {
                    controller.sendCommand("Home")
                }
                remoteButton(icon: "gearshape.fill", title: "Menu") {
                    controller.sendCommand("Menu")
                }
            }

            // Volume & Channel controls
            HStack(spacing: 40) {
                VStack(spacing: 12) {
                    remoteButton(icon: "speaker.plus.fill", title: "Vol +") {
                        controller.adjustVolume(delta: 2)
                    }
                    Text("VOL")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    remoteButton(icon: "speaker.minus.fill", title: "Vol -") {
                        controller.adjustVolume(delta: -2)
                    }
                }

                VStack(spacing: 12) {
                    remoteButton(icon: "chevron.up.chevron.down", title: "Ch +") {
                        controller.sendCommand("Channel Up")
                    }
                    Text("CH")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    remoteButton(icon: "chevron.down.chevron.up", title: "Ch -") {
                        controller.sendCommand("Channel Down")
                    }
                }
            }
        }
    }

    // MARK: - Touchpad Mode Content
    private var touchpadContent: some View {
        VStack(spacing: 20) {
            ZStack {
                RoundedRectangle(cornerRadius: 24)
                    .fill(Color.secondary.opacity(0.12))
                    .frame(height: 260)

                VStack(spacing: 12) {
                    Image(systemName: "hand.draw")
                        .font(.system(size: 40))
                        .foregroundColor(.accentColor)
                    Text("Swipe to Navigate · Tap to Select")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .gesture(
                DragGesture(minimumDistance: 10)
                    .onEnded { value in
                        if abs(value.translation.width) > abs(value.translation.height) {
                            if value.translation.width > 0 { controller.sendCommand("Swipe Right") }
                            else { controller.sendCommand("Swipe Left") }
                        } else {
                            if value.translation.height > 0 { controller.sendCommand("Swipe Down") }
                            else { controller.sendCommand("Swipe Up") }
                        }
                    }
            )

            HStack(spacing: 20) {
                Button(action: { controller.sendCommand("Left Click") }) {
                    Text("Left Click")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }
                Button(action: { controller.sendCommand("Right Click") }) {
                    Text("Right Click")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }
            }
        }
    }

    // MARK: - Numpad Mode Content
    private var numpadContent: some View {
        VStack(spacing: 16) {
            let rows = [
                ["1", "2", "3"],
                ["4", "5", "6"],
                ["7", "8", "9"],
                ["Exit", "0", "⌫"]
            ]

            ForEach(rows, id: \.self) { row in
                HStack(spacing: 16) {
                    ForEach(row, id: \.self) { key in
                        Button(action: { controller.sendCommand("Key \(key)") }) {
                            Text(key)
                                .font(.title3.bold())
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.secondary.opacity(0.15))
                                .cornerRadius(12)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Utility Buttons Grid (Delete, Shot, Config, Voice Search)
    private var utilityButtonsGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                utilityButton(icon: "trash", title: "Delete") {
                    controller.sendCommand("Delete")
                }
                utilityButton(icon: "camera", title: "Shot") {
                    controller.sendCommand("Screenshot")
                }
                utilityButton(icon: "slider.horizontal.3", title: "Config") {
                    controller.sendCommand("Config")
                }
            }

            Button(action: { controller.sendCommand("Voice Search") }) {
                HStack {
                    Image(systemName: "mic.fill")
                        .foregroundColor(.red)
                    Text("Voice Search")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.secondary.opacity(0.15))
                .cornerRadius(14)
            }
        }
    }

    private func remoteButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.caption2)
            }
            .frame(width: 70, height: 60)
            .background(Color.secondary.opacity(0.15))
            .cornerRadius(12)
        }
    }

    private func utilityButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.secondary.opacity(0.12))
            .cornerRadius(10)
        }
    }
}
