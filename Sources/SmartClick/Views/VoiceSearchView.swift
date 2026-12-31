#if canImport(SwiftUI)
import SwiftUI
import Speech
import AVFoundation
import SmartClickCore

struct CommandResultItem: Identifiable, Sendable {
    let id = UUID()
    let description: String
    var status: String
}

public struct VoiceSearchView<T: ITvController>: View {
    @ObservedObject var controller: T
    @ObservedObject var localization = LocalizationManager.shared
    @Environment(\.presentationMode) var presentationMode

    @State private var state: VoiceCommandSession.State = .listening
    @State private var recognizedText: String = ""
    @State private var feedbackMessage: String = ""
    @State private var permissionDenied: Bool = false
    @State private var serviceUnavailable: Bool = false
    @State private var pendingQueryToType: String? = nil
    @State private var commandResults: [CommandResultItem] = []
    @State private var commandTask: Task<Void, Never>? = nil

    @State private var audioEngine = AVAudioEngine()
    @State private var speechRecognizer: SFSpeechRecognizer?
    @State private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    @State private var recognitionTask: SFSpeechRecognitionTask?
    @State private var session = VoiceCommandSession(language: LocalizationManager.shared.currentLanguage.rawValue)

    public init(controller: T) {
        self.controller = controller
    }

    public var body: some View {
        VStack(spacing: 30) {
            HStack {
                Spacer()
                Button(action: {
                    session.closeSession()
                    stopRecording()
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()

            Spacer()

            if permissionDenied {
                Image(systemName: "mic.slash.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.orange)

                Text(localization.localized("voice_permission_dialog_title"))
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)

                Text(localization.localized("voice_permission_dialog_message"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Button(localization.localized("open_settings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 10)

            } else if serviceUnavailable {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.orange)

                Text(localization.localized("voice_search"))
                    .font(.title2.bold())

                Text(localization.localized("voice_error_service_unavailable"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

            } else {
                ZStack {
                    Circle()
                        .fill(state == .listening ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                        .frame(width: 100, height: 100)
                        .scaleEffect(state == .listening ? 1.2 : 1.0)
                        .animation(state == .listening ? Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true) : .default, value: state)

                    Image(systemName: state == .listening ? "mic.fill" : (state == .processing ? "waveform.and.mic" : "checkmark.circle.fill"))
                        .font(.system(size: 48))
                        .foregroundColor(state == .listening ? .red : .accentColor)
                }

                Text(localization.localized("voice_search"))
                    .font(.title2.bold())

                Text(statusTitle)
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.secondary.opacity(0.2))
                    .foregroundColor(.primary)
                    .cornerRadius(8)

                if !recognizedText.isEmpty {
                    VStack(spacing: 8) {
                        Text(localization.localized("voice_sheet_quote", recognizedText))
                            .font(.body.italic())
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        if !feedbackMessage.isEmpty {
                            Text(feedbackMessage)
                                .font(.subheadline.bold())
                                .foregroundColor(.accentColor)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                    }
                }

                if !commandResults.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(commandResults) { item in
                            HStack {
                                Text(item.description)
                                    .font(.subheadline)
                                Spacer()
                                Text(item.status)
                                    .font(.subheadline.bold())
                                    .foregroundColor(item.status == localization.localized("cmd_status_sent") ? .green : .orange)
                            }
                            .padding(.horizontal, 24)
                        }
                    }
                }

                if let query = pendingQueryToType {
                    VStack(spacing: 12) {
                        Text(localization.localized("select_search_box_prompt"))
                            .font(.subheadline.bold())
                            .foregroundColor(.orange)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)

                        Button(action: {
                            Task {
                                await controller.sendCommand(.text(query))
                                feedbackMessage = localization.localized("voice_sheet_done")
                                pendingQueryToType = nil
                            }
                        }) {
                            Text(localization.localized("type_query_button", query))
                                .fontWeight(.semibold)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(Color.accentColor)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.top, 10)
                }

                if case .listening = state {
                    Button(action: {
                        session.userTappedDone()
                    }) {
                        Text(localization.localized("done"))
                            .fontWeight(.semibold)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 10)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                    .padding(.top, 10)
                }

                if case .result = state, pendingQueryToType == nil {
                    Button(localization.localized("try_again")) {
                        startListening()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 10)
                }
            }

            Spacer()
        }
        .navigationTitle(localization.localized("voice_search"))
        .onAppear {
            session = VoiceCommandSession(language: localization.currentLanguage.rawValue)
            setupSessionCallbacks()
            setupAndStart()
        }
        .onDisappear {
            commandTask?.cancel()
            session.closeSession()
            stopRecording()
        }
    }

    private var statusTitle: String {
        switch state {
        case .listening:
            return localization.localized("voice_listening")
        case .processing:
            return localization.localized("voice_sheet_processing")
        case .result:
            return localization.localized("voice_sheet_done")
        case .error(let msg):
            return msg
        }
    }

    private var currentProtocolType: String {
        if controller is SamsungTizenController { return "samsung" }
        if controller is LgWebOsController { return "lg" }
        if controller is RokuController { return "roku" }
        if controller is SonyController { return "sony" }
        if controller is VizioController { return "vizio" }
        if controller is AndroidTvController { return "androidtv" }
        if controller is PanasonicController { return "panasonic" }
        if controller is PhilipsController { return "philips" }
        return "samsung"
    }

    private func setupSessionCallbacks() {
        session.onStateChanged = { newState in
            Task { @MainActor in
                self.state = newState
            }
        }

        session.onStopAudio = {
            Task { @MainActor in
                stopAudioEngineOnly()
            }
        }

        session.onEndAudio = {
            Task { @MainActor in
                recognitionRequest?.endAudio()
            }
        }

        session.onSendCommand = { intent in
            commandTask = Task { @MainActor in
                ConnectionLogStore.shared.addLog("Voice: Recognized: \(recognizedText)")
                let parsedIntents = IntentParser.parseAll(recognizedText, language: localization.currentLanguage.rawValue)
                let intentSummary = parsedIntents.map { "\($0.intent) (x\($0.count))" }.joined(separator: ", ")
                ConnectionLogStore.shared.addLog("Voice: Parsed intents: \(intentSummary)")
                await executeParsedIntents(parsedIntents)
            }
        }
    }

    private func setupAndStart() {
        let langCode = localization.currentLanguage.rawValue
        let locale: Locale
        switch langCode {
        case "vi": locale = Locale(identifier: "vi_VN")
        case "zh-CN": locale = Locale(identifier: "zh_CN")
        case "pt-BR": locale = Locale(identifier: "pt_BR")
        default: locale = Locale(identifier: langCode)
        }

        speechRecognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer(locale: Locale(identifier: "en_US"))

        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            serviceUnavailable = true
            return
        }

        SFSpeechRecognizer.requestAuthorization { authStatus in
            Task { @MainActor in
                guard authStatus == .authorized else {
                    permissionDenied = true
                    ConnectionLogStore.shared.addLog("Voice: Permission denied: speech recognition")
                    return
                }

                let requestPermission: (@escaping (Bool) -> Void) -> Void = { completion in
                    if #available(iOS 17.0, *) {
                        AVAudioApplication.requestRecordPermission(completionHandler: completion)
                    } else {
                        AVAudioSession.sharedInstance().requestRecordPermission(completion)
                    }
                }

                requestPermission { granted in
                    Task { @MainActor in
                        guard granted else {
                            permissionDenied = true
                            ConnectionLogStore.shared.addLog("Voice: Permission denied: microphone")
                            return
                        }
                        startListening()
                    }
                }
            }
        }
    }

    private func startListening() {
        stopRecording()
        state = .listening
        recognizedText = ""
        feedbackMessage = ""
        pendingQueryToType = nil
        commandResults = []
        session.startSession()

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("Audio session setup error: \(error)")
            ConnectionLogStore.shared.addLog("Voice: Audio session error: \(error.localizedDescription)")
        }

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { return }
        recognitionRequest.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode

        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { result, error in
            var isFinal = false
            if let result = result {
                let transcribed = result.bestTranscription.formattedString
                Task { @MainActor in
                    self.recognizedText = transcribed
                    isFinal = result.isFinal
                    if isFinal {
                        session.didReceiveFinalResult(transcribed)
                    } else {
                        session.didReceivePartialResult(transcribed)
                    }
                }
            }

            if let error = error {
                print("Recognition task error: \(error)")
                ConnectionLogStore.shared.addLog("Voice: Recognition task error: \(error.localizedDescription)")
                stopRecording()
            }
        }

        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            recognitionRequest.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            print("Audio engine start error: \(error)")
            ConnectionLogStore.shared.addLog("Voice: Audio engine error: \(error.localizedDescription)")
        }
    }

    private func stopAudioEngineOnly() {
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
    }

    private func stopRecording() {
        stopAudioEngineOnly()
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil

        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func executeParsedIntents(_ parsedIntents: [ParsedIntent]) async {
        let proto = currentProtocolType
        var results: [CommandResultItem] = []
        var connectionLost = false

        for item in parsedIntents {
            if Task.isCancelled { return }
            let desc = description(for: item.intent, count: item.count)
            guard case .connected = controller.connectionState else {
                connectionLost = true
                let status = localization.localized("cmd_status_failed")
                results.append(CommandResultItem(description: desc, status: status))
                ConnectionLogStore.shared.addLog("Voice: Command '\(desc)' result: \(status)")
                continue
            }

            if connectionLost {
                let status = localization.localized("cmd_status_failed")
                results.append(CommandResultItem(description: desc, status: status))
                ConnectionLogStore.shared.addLog("Voice: Command '\(desc)' result: \(status)")
                continue
            }

            guard TvCapabilityChecker.supports(protocolType: proto, intent: item.intent) else {
                let status = localization.localized("cmd_status_unsupported")
                results.append(CommandResultItem(description: desc, status: status))
                ConnectionLogStore.shared.addLog("Voice: Command '\(desc)' result: \(status)")
                continue
            }

            var status = localization.localized("cmd_status_sent")

            switch item.intent {
            case .volumeUp:
                for _ in 0..<item.count {
                    if Task.isCancelled { return }
                    guard case .connected = controller.connectionState else {
                        connectionLost = true
                        break
                    }
                    await controller.sendCommand(.volumeUp)
                    try? await Task.sleep(nanoseconds: 300_000_000)
                }
            case .volumeDown:
                for _ in 0..<item.count {
                    if Task.isCancelled { return }
                    guard case .connected = controller.connectionState else {
                        connectionLost = true
                        break
                    }
                    await controller.sendCommand(.volumeDown)
                    try? await Task.sleep(nanoseconds: 300_000_000)
                }
            case .mute:
                // Rule 3: Mute sent only 1 time regardless of count
                guard case .connected = controller.connectionState else {
                    connectionLost = true
                    break
                }
                await controller.sendCommand(.muteOn)
                try? await Task.sleep(nanoseconds: 300_000_000)
            case .home:
                await controller.sendCommand(.home)
            case .channelUp:
                await controller.sendCommand(.channelUp)
            case .channelDown:
                await controller.sendCommand(.channelDown)
            case .openApp(let appId):
                if let samsungCtrl = controller as? SamsungTizenController {
                    let apps = ChannelCatalog.loadChannels()
                    let matched = apps.first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched, let samsungId = app.protocolIds["samsung"] {
                        let success = await samsungCtrl.launchApp(appId: samsungId)
                        status = success ? localization.localized("cmd_status_sent") : localization.localized("cmd_status_failed")
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else if let lgCtrl = controller as? LgWebOsController {
                    let apps = ChannelCatalog.loadChannels()
                    let matched = apps.first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched, let lgId = app.protocolIds["lgwebos"] {
                        let success = await lgCtrl.launchApp(appId: lgId)
                        status = success ? localization.localized("cmd_status_sent") : localization.localized("cmd_status_failed")
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else if let panaCtrl = controller as? PanasonicController {
                    let matched = ChannelCatalog.loadChannels().first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched {
                        let success = await panaCtrl.launchApp(appId: app.appId)
                        status = success ? localization.localized("cmd_status_sent") : localization.localized("cmd_status_failed")
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else if let rokuCtrl = controller as? RokuController {
                    let apps = ChannelCatalog.loadChannels()
                    let matched = apps.first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched, let rokuId = app.protocolIds["roku"] {
                        let success = await rokuCtrl.launchApp(appId: rokuId)
                        status = success ? localization.localized("cmd_status_sent") : localization.localized("cmd_status_failed")
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else {
                    status = localization.localized("cmd_status_unsupported")
                }
            case .openAppAndSearch(let appId, let query):
                if let samsungCtrl = controller as? SamsungTizenController {
                    let apps = ChannelCatalog.loadChannels()
                    let matched = apps.first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched, let samsungId = app.protocolIds["samsung"] {
                        let success = await samsungCtrl.launchApp(appId: samsungId)
                        if success {
                            pendingQueryToType = query
                            status = localization.localized("cmd_status_sent")
                        } else {
                            status = localization.localized("cmd_status_failed")
                        }
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else if let lgCtrl = controller as? LgWebOsController {
                    let apps = ChannelCatalog.loadChannels()
                    let matched = apps.first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched, let lgId = app.protocolIds["lgwebos"] {
                        let success = await lgCtrl.launchApp(appId: lgId)
                        if success {
                            pendingQueryToType = query
                            status = localization.localized("cmd_status_sent")
                        } else {
                            status = localization.localized("cmd_status_failed")
                        }
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else if let rokuCtrl = controller as? RokuController {
                    let apps = ChannelCatalog.loadChannels()
                    let matched = apps.first { app in
                        app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                    }
                    if let app = matched, let rokuId = app.protocolIds["roku"] {
                        let success = await rokuCtrl.launchApp(appId: rokuId)
                        if success {
                            pendingQueryToType = query
                            status = localization.localized("cmd_status_sent")
                        } else {
                            status = localization.localized("cmd_status_failed")
                        }
                    } else {
                        status = localization.localized("cmd_status_failed")
                    }
                } else {
                    status = localization.localized("cmd_status_unsupported")
                }
            case .search(let query):
                pendingQueryToType = query
                status = "…"
            case .openChannel(let channelQuery):
                if let channelNum = TvChannelStore.shared.findChannel(byName: channelQuery) {
                    let digitsStr = String(channelNum)
                    for char in digitsStr {
                        if Task.isCancelled { return }
                        guard case .connected = controller.connectionState else {
                            connectionLost = true
                            break
                        }
                        if let digit = Int(String(char)) {
                            await controller.sendCommand(.numpad(digit))
                            try? await Task.sleep(nanoseconds: 300_000_000)
                        }
                    }
                    if !connectionLost && !Task.isCancelled {
                        guard case .connected = controller.connectionState else {
                            connectionLost = true
                            break
                        }
                        await controller.sendCommand(.ok)
                        try? await Task.sleep(nanoseconds: 300_000_000)
                    }
                    if connectionLost {
                        status = localization.localized("cmd_status_failed")
                    } else {
                        status = localization.localized("cmd_status_sent")
                        ConnectionLogStore.shared.addLog("Voice: Channel \(channelQuery) -> number \(channelNum)")
                    }
                } else {
                    status = localization.localized("channel_not_configured")
                    ConnectionLogStore.shared.addLog("Voice: Channel '\(channelQuery)' not configured")
                }
            case .back:
                await controller.sendCommand(.back)
            case .unknown:
                status = localization.localized("cmd_status_unsupported")
            }

            if case .connected = controller.connectionState {
                // connection active
            } else {
                connectionLost = true
                status = localization.localized("cmd_status_failed")
            }

            results.append(CommandResultItem(description: desc, status: status))
            ConnectionLogStore.shared.addLog("Voice: Command '\(desc)' result: \(status)")
            commandResults = results
            try? await Task.sleep(nanoseconds: 300_000_000)
        }

        if connectionLost {
            for j in results.count..<parsedIntents.count {
                let item = parsedIntents[j]
                let desc = description(for: item.intent, count: item.count)
                let status = localization.localized("cmd_status_failed")
                results.append(CommandResultItem(description: desc, status: status))
                ConnectionLogStore.shared.addLog("Voice: Command '\(desc)' result: \(status)")
            }
            commandResults = results
        }

        state = .result(recognizedText, .unknown(recognizedText))
    }

    private func description(for intent: VoiceIntent, count: Int) -> String {
        switch intent {
        case .volumeUp:
            let base = localization.localized("cmd_desc_volume_up")
            return count > 1 ? "\(base) (\(count)x)" : base
        case .volumeDown:
            let base = localization.localized("cmd_desc_volume_down")
            return count > 1 ? "\(base) (\(count)x)" : base
        case .mute:
            let base = localization.localized("cmd_desc_mute")
            return count > 1 ? "\(base) (\(count)x)" : base
        case .home:
            return localization.localized("cmd_desc_home")
        case .channelUp:
            return localization.localized("cmd_desc_channel_up")
        case .channelDown:
            return localization.localized("cmd_desc_channel_down")
        case .openApp(let app):
            return localization.localized("cmd_desc_open_app", app)
        case .openAppAndSearch(let app, let q):
            return localization.localized("cmd_desc_open_app_search", app, q)
        case .search(let q):
            return localization.localized("cmd_desc_search", q)
        case .openChannel(let q):
            return localization.localized("cmd_desc_open_channel", q)
        case .back:
            return localization.localized("cmd_desc_back")
        case .unknown(let t):
            return localization.localized("cmd_desc_command", t)
        }
    }
}
#endif
