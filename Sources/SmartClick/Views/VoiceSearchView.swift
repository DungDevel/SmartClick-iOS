#if canImport(SwiftUI)
import SwiftUI
import Speech
import AVFoundation
import SmartClickCore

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
                        Text(localization.currentLanguage == .vietnamese ? "Xong" : "Done")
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
            Task { @MainActor in
                await executeIntent(intent)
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
        session.startSession()

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("Audio session setup error: \(error)")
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

            if error != nil {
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

    private func executeIntent(_ intent: VoiceIntent) async {
        guard case .connected = controller.connectionState else {
            feedbackMessage = localization.localized("command_not_connected")
            return
        }

        switch intent {
        case .volumeUp:
            await controller.sendCommand(.volumeUp)
            feedbackMessage = controller.feedbackMessage ?? localization.localized("voice_sheet_done")
        case .volumeDown:
            await controller.sendCommand(.volumeDown)
            feedbackMessage = controller.feedbackMessage ?? localization.localized("voice_sheet_done")
        case .mute:
            await controller.sendCommand(.mute)
            feedbackMessage = controller.feedbackMessage ?? localization.localized("voice_sheet_done")
        case .home:
            await controller.sendCommand(.home)
            feedbackMessage = controller.feedbackMessage ?? localization.localized("voice_sheet_done")
        case .channelUp:
            await controller.sendCommand(.channelUp)
            feedbackMessage = controller.feedbackMessage ?? localization.localized("voice_sheet_done")
        case .channelDown:
            await controller.sendCommand(.channelDown)
            feedbackMessage = controller.feedbackMessage ?? localization.localized("voice_sheet_done")
        case .openApp(let appId):
            if controller is SamsungTizenController {
                feedbackMessage = localization.localized("command_not_supported")
            } else if let lgCtrl = controller as? LgWebOsController {
                let apps = ChannelCatalog.loadChannels()
                let matched = apps.first { app in
                    app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                }
                if let app = matched, let lgId = app.protocolIds["lgwebos"] {
                    let success = await lgCtrl.launchApp(appId: lgId)
                    feedbackMessage = success ? localization.localized("channels_app_launch_success") : localization.localized("channels_app_launch_failed")
                } else {
                    feedbackMessage = localization.localized("channels_app_launch_failed")
                }
            } else if let rokuCtrl = controller as? RokuController {
                let apps = ChannelCatalog.loadChannels()
                let matched = apps.first { app in
                    app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                }
                if let app = matched, let rokuId = app.protocolIds["roku"] {
                    let success = await rokuCtrl.launchApp(appId: rokuId)
                    feedbackMessage = success ? localization.localized("channels_app_launch_success") : localization.localized("channels_app_launch_failed")
                } else {
                    feedbackMessage = localization.localized("channels_app_launch_failed")
                }
            } else {
                feedbackMessage = localization.localized("command_not_supported")
            }
        case .openAppAndSearch(let appId, let query):
            if controller is SamsungTizenController {
                state = .result(recognizedText, intent)
                feedbackMessage = localization.localized("search_unsupported_samsung", recognizedText)
            } else if let lgCtrl = controller as? LgWebOsController {
                let apps = ChannelCatalog.loadChannels()
                let matched = apps.first { app in
                    app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                }
                if let app = matched, let lgId = app.protocolIds["lgwebos"] {
                    let success = await lgCtrl.launchApp(appId: lgId)
                    if success {
                        state = .result(recognizedText, intent)
                        pendingQueryToType = query
                    } else {
                        state = .result(recognizedText, intent)
                        feedbackMessage = localization.localized("channels_app_launch_failed")
                    }
                } else {
                    state = .result(recognizedText, intent)
                    feedbackMessage = localization.localized("channels_app_launch_failed")
                }
            } else if let rokuCtrl = controller as? RokuController {
                let apps = ChannelCatalog.loadChannels()
                let matched = apps.first { app in
                    app.appId.lowercased().contains(appId.lowercased()) || app.name.lowercased().contains(appId.lowercased())
                }
                if let app = matched, let rokuId = app.protocolIds["roku"] {
                    let success = await rokuCtrl.launchApp(appId: rokuId)
                    if success {
                        state = .result(recognizedText, intent)
                        pendingQueryToType = query
                    } else {
                        state = .result(recognizedText, intent)
                        feedbackMessage = localization.localized("channels_app_launch_failed")
                    }
                } else {
                    state = .result(recognizedText, intent)
                    feedbackMessage = localization.localized("channels_app_launch_failed")
                }
            } else {
                state = .result(recognizedText, intent)
                feedbackMessage = localization.localized("command_not_supported")
            }
        case .search(let query):
            if controller is SamsungTizenController {
                state = .result(recognizedText, intent)
                feedbackMessage = localization.localized("search_unsupported_samsung", recognizedText)
            } else {
                state = .result(recognizedText, intent)
                pendingQueryToType = query
            }
        case .unknown:
            feedbackMessage = localization.localized("voice_unrecognized")
        }
    }
}
#endif
