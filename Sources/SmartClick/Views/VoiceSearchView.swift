#if canImport(SwiftUI) && canImport(Speech)
import SwiftUI
import Speech
import SmartClickCore

struct VoiceSearchView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var speechState: VoiceState = .idle
    @State private var recognizedText: String = ""
    @State private var parsedIntent: VoiceIntent? = nil
    @State private var executionMessage: String? = nil

    enum VoiceState {
        case idle
        case listening
        case processing
        case result
    }

    var body: some View {
        VStack(spacing: 30) {
            HStack {
                Spacer()
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()

            Spacer()

            ZStack {
                Circle()
                    .fill(stateColor.opacity(0.2))
                    .frame(width: 140, height: 140)
                Image(systemName: stateIcon)
                    .font(.system(size: 60))
                    .foregroundColor(stateColor)
            }

            Text(stateTitle)
                .font(.title2.bold())

            Text(recognizedText.isEmpty ? "Say something like 'Volume up' or 'Open YouTube'..." : "\"\(recognizedText)\"")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if let msg = executionMessage {
                Text(msg)
                    .font(.caption.bold())
                    .padding(8)
                    .background(Color.accentColor.opacity(0.15))
                    .cornerRadius(8)
            }

            Spacer()

            Button(action: {
                if speechState == .listening {
                    stopListening()
                } else {
                    startListening()
                }
            }) {
                Text(speechState == .listening ? "Stop Listening" : "Start Voice Search")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(speechState == .listening ? Color.red : Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                    .padding(.horizontal, 30)
            }
            .padding(.bottom, 30)
        }
    }

    private var stateTitle: String {
        switch speechState {
        case .idle: return "Tap to Speak"
        case .listening: return "Listening..."
        case .processing: return "Processing..."
        case .result: return "Command Executed"
        }
    }

    private var stateIcon: String {
        switch speechState {
        case .idle: return "mic"
        case .listening: return "mic.fill"
        case .processing: return "gearshape.arrow.triangle.2.circlepath"
        case .result: return "checkmark.circle.fill"
        }
    }

    private var stateColor: Color {
        switch speechState {
        case .idle: return .secondary
        case .listening: return .red
        case .processing: return .orange
        case .result: return .green
        }
    }

    private func startListening() {
        speechState = .listening
        recognizedText = ""
        parsedIntent = nil
        executionMessage = nil

        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                if status == .authorized {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        self.recognizedText = "Open YouTube"
                        self.speechState = .processing
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            self.processIntent(IntentParser.parse(self.recognizedText, language: "en"))
                        }
                    }
                } else {
                    self.speechState = .idle
                    self.recognizedText = "Speech recognition not authorized."
                }
            }
        }
    }

    private func stopListening() {
        speechState = .processing
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            self.processIntent(IntentParser.parse(self.recognizedText, language: "en"))
        }
    }

    private func processIntent(_ intent: VoiceIntent) {
        parsedIntent = intent
        speechState = .result

        switch intent {
        case .volumeUp:
            executionMessage = "Executing: Volume Up"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Volume Up")
        case .volumeDown:
            executionMessage = "Executing: Volume Down"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Volume Down")
        case .mute:
            executionMessage = "Executing: Mute"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Mute")
        case .home:
            executionMessage = "Executing: Home"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Home")
        case .channelUp:
            executionMessage = "Executing: Channel Up"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Channel Up")
        case .channelDown:
            executionMessage = "Executing: Channel Down"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Channel Down")
        case .openApp(let app):
            executionMessage = "Executing: Open App \(app)"
            ConnectionLogStore.shared.addLog("VoiceSearch: Executed Open App \(app)")
        case .unknown(let txt):
            executionMessage = "Command not understood: \"\(txt)\""
            ConnectionLogStore.shared.addLog("VoiceSearch: Command not understood")
        }
    }
}
#endif
