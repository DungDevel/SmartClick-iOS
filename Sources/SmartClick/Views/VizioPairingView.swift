#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct VizioPairingView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @StateObject private var session = VizioPairingSession()

    @State private var ipAddress: String
    private var onPaired: (() -> Void)?

    init(initialIp: String = "", onPaired: (() -> Void)? = nil) {
        _ipAddress = State(initialValue: initialIp)
        self.onPaired = onPaired
    }
    @State private var pinCode: String = ""

    private var canStart: Bool {
        switch session.pairingState {
        case .idle, .failed, .success: return true
        default: return false
        }
    }

    var body: some View {
        Form {
            Section(header: Text(localization.localized("vizio_pairing_title"))) {
                Text(localization.localized("vizio_pairing_desc"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField(localization.localized("manual_ip_hint"), text: $ipAddress)
                    .keyboardType(.numbersAndPunctuation)
                    .disabled(!canStart)

                if session.pairingState == .waitingForPin || session.pairingState == .pairing {
                    TextField(localization.localized("enter_pin_prompt"), text: $pinCode)
                        .keyboardType(.asciiCapable)
                }
            }

            Section {
                if case .connecting = session.pairingState {
                    HStack {
                        ProgressView()
                        Text(session.feedbackMessage)
                            .foregroundColor(.secondary)
                    }
                } else if case .waitingForPin = session.pairingState {
                    HStack {
                        Image(systemName: "key.fill")
                            .foregroundColor(.orange)
                        Text(session.feedbackMessage)
                            .foregroundColor(.orange)
                    }
                } else if case .pairing = session.pairingState {
                    HStack {
                        ProgressView()
                        Text(session.feedbackMessage)
                            .foregroundColor(.secondary)
                    }
                } else if case .success = session.pairingState {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                        Text(session.feedbackMessage)
                            .foregroundColor(.green)
                    }
                } else if case .failed(let err) = session.pairingState {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(err)
                            .foregroundColor(.red)
                    }
                }

                if canStart {
                    Button(localization.localized("pair_button")) {
                        let trimmedIp = ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmedIp.isEmpty else { return }
                        session.startPairing(ipAddress: trimmedIp)
                    }
                    .buttonStyle(.borderedProminent)
                } else if session.pairingState == .waitingForPin {
                    Button(localization.localized("ok_btn")) {
                        let trimmedPin = pinCode.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmedPin.isEmpty else { return }
                        session.providePin(trimmedPin)
                    }
                    .buttonStyle(.borderedProminent)
                }

                Button(localization.localized("cancel")) {
                    session.cancel()
                    pinCode = ""
                }
                .foregroundColor(.secondary)
            }
        }
        .navigationTitle(localization.localized("vizio_pairing_title"))
        .onChange(of: session.pairingState) { _, state in
            if state == .success {
                UserDefaults.standard.set("vizio", forKey: "tvProtocol")
                onPaired?()
            }
        }
    }
}
#endif
