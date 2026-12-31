#if canImport(SwiftUI)
import SwiftUI
import UIKit
import SmartClickCore

struct RemoteView<T: ITvController>: View {
    @ObservedObject var controller: T
    @ObservedObject private var localization = LocalizationManager.shared
    @State private var ipInput: String = ""
    @State private var typedText: String = ""
    @State private var showVoiceSearch: Bool = false
    @State private var showPowerConfirm: Bool = false
    @State private var showUnsupported: Bool = false
    @State private var isSwitchingChannel: Bool = false
    @State private var showIpError: Bool = false
    @ObservedObject private var channelStore = TvChannelStore.shared
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"
    @AppStorage("isHapticEnabled") private var isHapticEnabled: Bool = true

    var body: some View {
        VStack(spacing: 16) {
            // Connection Status & Manual IP Input Banner
            connectionHeader

            // Keyboard Text Input Bar (Part 2)
            HStack(spacing: 8) {
                TextField(localization.localized("send_text_to_tv"), text: $typedText)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button(localization.localized("go")) {
                    if !typedText.isEmpty {
                        send(.text(typedText))
                        typedText = ""
                    }
                }
                .buttonStyle(.borderedProminent)

                Button(action: { send(.backspace) }) {
                    Image(systemName: "delete.left")
                }
                .buttonStyle(.bordered)

                Button("↵") {
                    send(.enter)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)

            // Mode Selector Segmented Control
            Picker(localization.localized("input_mode"), selection: $controller.inputMode) {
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

                    // Extra Utility Buttons
                    utilityButtonsGrid
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .navigationTitle(localization.localized("tab_remote"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = isConnectedState }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: isConnectedState) { _, connected in
            UIApplication.shared.isIdleTimerDisabled = connected
        }
        .onAppear {
            if let active = TvDeviceStore.shared.devices.first(where: { $0.isActive }) ?? TvDeviceStore.shared.devices.first {
                ipInput = active.ipAddress
            }
        }
    }

    private var supportsFavorites: Bool {
        if tvProtocol == "samsung" {
            return SamsungKeyMapper.mapCommand(.favorites) != nil
        } else if tvProtocol == "lg" {
            let m = LgKeyMapper.mapCommand(.favorites)
            return m.uri != nil || m.pointerKey != nil || m.rawPayload != nil
        } else if tvProtocol == "roku" {
            return RokuKeyMapper.mapCommand(.favorites) != nil
        } else if tvProtocol == "sony" {
            return SonyKeyMapper.mapCommand(.favorites) != nil
        } else if tvProtocol == "vizio" {
            return VizioKeyMapper.mapCommand(.favorites) != nil
        } else if tvProtocol == "androidtv" {
            return AndroidTvKeyMapper.mapCommand(.favorites) != nil
        } else if tvProtocol == "panasonic" {
            return PanasonicKeyMapper.mapCommand(.favorites) != nil
        } else if tvProtocol == "philips" {
            return PhilipsKeyMapper.mapCommand(.favorites) != nil
        }
        return false
    }

    private func isSupported(_ command: RemoteCommand) -> Bool {
        if tvProtocol == "samsung" {
            return SamsungKeyMapper.mapCommand(command) != nil
        } else if tvProtocol == "lg" {
            let m = LgKeyMapper.mapCommand(command)
            return m.uri != nil || m.pointerKey != nil || m.rawPayload != nil
        } else if tvProtocol == "roku" {
            return RokuKeyMapper.mapCommand(command) != nil
        } else if tvProtocol == "sony" {
            return SonyKeyMapper.mapCommand(command) != nil
        } else if tvProtocol == "vizio" {
            return VizioKeyMapper.mapCommand(command) != nil
        } else if tvProtocol == "androidtv" {
            return AndroidTvKeyMapper.mapCommand(command) != nil
        } else if tvProtocol == "panasonic" {
            return PanasonicKeyMapper.mapCommand(command) != nil
        } else if tvProtocol == "philips" {
            return PhilipsKeyMapper.mapCommand(command) != nil
        }
        return false
    }

    @ViewBuilder
    private var mediaControlRow: some View {
        let commands: [(RemoteCommand, String)] = [
            (.rewind, "backward.fill"),
            (.play, "play.fill"),
            (.pause, "pause.fill"),
            (.fastForward, "forward.fill"),
            (.input, "tv")
        ]
        let supported = commands.filter { isSupported($0.0) }
        if !supported.isEmpty {
            HStack(spacing: 12) {
                ForEach(supported, id: \.1) { cmd, icon in
                    Button(action: { send(cmd) }) {
                        Image(systemName: icon)
                            .font(.system(size: 18))
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.secondary.opacity(0.15))
                            .cornerRadius(12)
                    }
                }
            }
        }
    }

    private func connectOrUpdate() {
        ipInput = ipInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard TvIpValidator.isValidLocalIp(ipInput) else {
            showIpError = true
            return
        }
        showIpError = false
        let store = TvDeviceStore.shared
        let active = store.devices.first(where: { $0.isActive }) ?? store.devices.first
        if active?.protocolType == "sony", let oldIp = active?.ipAddress, oldIp != ipInput {
            if let psk = KeychainHelper.shared.read(key: "sony_psk_\(oldIp)") {
                KeychainHelper.shared.save(key: "sony_psk_\(ipInput)", value: psk)
                KeychainHelper.shared.delete(key: "sony_psk_\(oldIp)")
            }
        }
        if active?.ipAddress == ipInput {
            Task { await controller.connect(ipAddress: ipInput) }
        } else {
            store.updateActiveDeviceIp(ipInput)
        }
    }

    private var connectionHeader: some View {
        VStack(spacing: 8) {
            HStack {
                switch controller.connectionState {
                case .connected(let name):
                    Circle().fill(Color.green).frame(width: 10, height: 10)
                    Text("\(name) · \(localization.localized("connected"))")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                    Button(localization.localized("disconnect")) {
                        Task { await controller.disconnect() }
                    }
                    .font(.caption)
                    .buttonStyle(.bordered)

                case .connecting:
                    ProgressView().scaleEffect(0.8)
                    Text(localization.localized("connecting"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()

                case .waitingForApproval:
                    ProgressView().scaleEffect(0.8)
                    Text(localization.localized("confirm_on_tv_message"))
                        .font(.subheadline)
                        .foregroundColor(.orange)
                    Spacer()

                case .error(let msg):
                    Circle().fill(Color.red).frame(width: 10, height: 10)
                    Text("\(localization.localized("failed")): \(msg)")
                        .font(.caption)
                        .foregroundColor(.red)
                    Spacer()

                case .disconnected:
                    Circle().fill(Color.gray).frame(width: 10, height: 10)
                    Text(localization.localized("disconnected"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
            }
            .padding(.horizontal)

            if case .disconnected = controller.connectionState {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        TextField(localization.localized("ip_address_label"), text: $ipInput)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.numbersAndPunctuation)
                        Button(localization.localized("connect_tv")) {
                            connectOrUpdate()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    if showIpError {
                        Text(localization.localized("invalid_local_ip"))
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                .padding(.horizontal)
            } else if case .error = controller.connectionState {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 10) {
                        TextField(localization.localized("ip_address_label"), text: $ipInput)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.numbersAndPunctuation)
                        Button(localization.localized("try_again")) {
                            connectOrUpdate()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    if showIpError {
                        Text(localization.localized("invalid_local_ip"))
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.top, 8)
        .onChange(of: ipInput) { _, _ in
            showIpError = false
        }
    }

    private var isConnectedState: Bool {
        switch controller.connectionState {
        case .connected: return true
        default: return false
        }
    }

    private var dpadContent: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.secondary.opacity(0.1))
                    .frame(width: 220, height: 220)

                RepeatPressButton(command: .dPadUp, isConnected: { isConnectedState }, isHapticEnabled: isHapticEnabled, action: { cmd in await controller.sendCommand(cmd) }) {
                    Image(systemName: "chevron.up")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 110, y: 35)

                RepeatPressButton(command: .dPadDown, isConnected: { isConnectedState }, isHapticEnabled: isHapticEnabled, action: { cmd in await controller.sendCommand(cmd) }) {
                    Image(systemName: "chevron.down")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 110, y: 185)

                RepeatPressButton(command: .dPadLeft, isConnected: { isConnectedState }, isHapticEnabled: isHapticEnabled, action: { cmd in await controller.sendCommand(cmd) }) {
                    Image(systemName: "chevron.left")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 35, y: 110)

                RepeatPressButton(command: .dPadRight, isConnected: { isConnectedState }, isHapticEnabled: isHapticEnabled, action: { cmd in await controller.sendCommand(cmd) }) {
                    Image(systemName: "chevron.right")
                        .font(.title2.bold())
                        .frame(width: 60, height: 60)
                }
                .position(x: 185, y: 110)

                Button(action: { send(.ok) }) {
                    Text(localization.localized("ok_btn"))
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

            HStack(spacing: 30) {
                remoteButton(icon: "arrow.uturn.backward", title: localization.localized("back")) { send(.back) }
                remoteButton(icon: "house.fill", title: localization.localized("btn_home")) { send(.home) }
                remoteButton(icon: "gearshape.fill", title: localization.localized("btn_menu")) { send(.menu) }
            }

            HStack(spacing: 40) {
                VStack(spacing: 12) {
                    repeatRemoteButton(icon: "speaker.plus.fill", title: "+", command: .volumeUp)
                    Text(localization.localized("vol")).font(.caption2).foregroundColor(.secondary)
                    repeatRemoteButton(icon: "speaker.minus.fill", title: "-", command: .volumeDown)
                }

                VStack(spacing: 12) {
                    repeatRemoteButton(icon: "chevron.up.chevron.down", title: "±", command: .channelUp)
                    Text(localization.localized("ch")).font(.caption2).foregroundColor(.secondary)
                    repeatRemoteButton(icon: "chevron.down.chevron.up", title: "∓", command: .channelDown)
                }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }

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
                    Text(localization.localized("swipe_to_navigate"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .onTapGesture { send(.ok) }
            .gesture(
                DragGesture(minimumDistance: 10)
                    .onEnded { value in
                        if abs(value.translation.width) > abs(value.translation.height) {
                            if value.translation.width > 0 { send(.dPadRight) }
                            else { send(.dPadLeft) }
                        } else {
                            if value.translation.height > 0 { send(.dPadDown) }
                            else { send(.dPadUp) }
                        }
                    }
            )

            HStack(spacing: 12) {
                Button(action: { send(.back) }) {
                    Label(localization.localized("back"), systemImage: "arrow.uturn.backward")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }
                Button(action: { send(.ok) }) {
                    Text(localization.localized("ok_btn"))
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }
                Button(action: { send(.home) }) {
                    Label(localization.localized("btn_home"), systemImage: "house.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }
            }
        }
    }

    private var numpadContent: some View {
        VStack(spacing: 16) {
            favoriteChannels
            let rows = [
                ["1", "2", "3"],
                ["4", "5", "6"],
                ["7", "8", "9"],
                [localization.localized("exit"), "0", "⌫"]
            ]

            ForEach(rows, id: \.self) { row in
                HStack(spacing: 16) {
                    ForEach(row, id: \.self) { key in
                        Button(action: {
                            if let digit = Int(key) {
                                send(.numpad(digit))
                            } else if key == "⌫" {
                                send(.backspace)
                            } else {
                                send(.home)
                            }
                        }) {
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

    private var utilityButtonsGrid: some View {
        VStack(spacing: 12) {
            mediaControlRow

            HStack(spacing: 12) {
                utilityButton(icon: "power", title: localization.localized("power")) { showPowerConfirm = true }
                utilityButton(icon: "speaker.slash.fill", title: localization.localized("mute")) { send(.mute) }
                if supportsFavorites {
                    utilityButton(icon: "star.fill", title: localization.localized("btn_favorites")) { send(.favorites) }
                }
            }
            .alert(isPresented: $showPowerConfirm) {
                Alert(
                    title: Text(localization.localized("power")),
                    message: Text(localization.localized("power_off_confirm")),
                    primaryButton: .destructive(Text(localization.localized("power"))) { send(.power) },
                    secondaryButton: .cancel(Text(localization.localized("cancel")))
                )
            }

            HStack(spacing: 12) {
                utilityButton(icon: "trash", title: localization.localized("delete")) { showUnsupported = true }
                utilityButton(icon: "camera", title: localization.localized("shot")) { showUnsupported = true }
                utilityButton(icon: "slider.horizontal.3", title: localization.localized("config")) { showUnsupported = true }
            }
            .alert(isPresented: $showUnsupported) {
                Alert(title: Text(localization.localized("not_supported")))
            }

            Button(action: { showVoiceSearch = true }) {
                HStack {
                    Image(systemName: "mic.fill")
                        .foregroundColor(.red)
                    Text(localization.localized("voice_search"))
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.secondary.opacity(0.15))
                .cornerRadius(14)
            }
            .sheet(isPresented: $showVoiceSearch) {
                VoiceSearchView(controller: controller)
            }
        }
    }

    @ViewBuilder
    private var favoriteChannels: some View {
        if !channelStore.channels.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(channelStore.channels) { channel in
                        Button(channel.name) { openChannel(channel.number) }
                            .buttonStyle(.bordered)
                            .disabled(isSwitchingChannel)
                    }
                }
            }
        }
    }

    private func openChannel(_ number: Int) {
        guard !isSwitchingChannel else { return }
        isSwitchingChannel = true
        if isHapticEnabled {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        Task { @MainActor in
            defer { isSwitchingChannel = false }
            for character in String(number) {
                guard let digit = character.wholeNumberValue,
                    case .connected = controller.connectionState else { return }
                await controller.sendCommand(.numpad(digit))
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            guard case .connected = controller.connectionState else { return }
            await controller.sendCommand(.ok)
        }
    }

    private func send(_ command: RemoteCommand) {
        if isHapticEnabled {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }
        Task { await controller.sendCommand(command) }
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

    @ViewBuilder
    private func repeatRemoteButton(icon: String, title: String, command: RemoteCommand) -> some View {
        RepeatPressButton(command: command, isConnected: { isConnectedState }, isHapticEnabled: isHapticEnabled, action: { cmd in
            await controller.sendCommand(cmd)
        }) {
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
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
                    .font(.subheadline.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.secondary.opacity(0.15))
            .cornerRadius(12)
        }
    }
}
#endif
