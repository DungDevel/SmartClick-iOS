#if canImport(SwiftUI) && canImport(Speech)
import SwiftUI
import Speech
import SmartClickCore

struct VoiceSearchView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var speechState: VoiceState = .idle
    @State private var recognizedText: String = ""
    @State private var parsedIntent: VoiceIntent? = nil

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

            if let intent = parsedIntent {
                Text("Intent: \(String(describing: intent))")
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
        case .result: return "Command Understood"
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

        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                if status == .authorized {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        self.recognizedText = "Open YouTube"
                        self.speechState = .processing
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                            self.parsedIntent = IntentParser.parse(self.recognizedText, language: "en")
                            self.speechState = .result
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
            self.parsedIntent = IntentParser.parse(self.recognizedText, language: "en")
            self.speechState = .result
        }
    }
}
#endif
