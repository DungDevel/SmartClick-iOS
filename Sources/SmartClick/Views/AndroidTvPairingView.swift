#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AndroidTvPairingView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @StateObject private var session = AndroidTvPairingSession()

    @State private var ipAddress: String = ""
    @State private var pinCode: String = ""

    var body: some View {
        Form {
            Section(header: Text(localization.localized("android_tv_pairing_title"))) {
                Text(localization.localized("android_tv_pairing_desc"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                TextField(localization.localized("manual_ip_hint"), text: $ipAddress)
                    .keyboardType(.numbersAndPunctuation)

                TextField(localization.localized("enter_pin_prompt"), text: $pinCode)
                    .keyboardType(.asciiCapable)
            }

            Section {
                if case .connecting = session.pairingState {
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

                Button(localization.localized("pair_button")) {
                    let trimmedIp = ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
                    let trimmedPin = pinCode.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedIp.isEmpty, trimmedPin.count == 6 else { return }
                    session.startPairing(ipAddress: trimmedIp, pin: trimmedPin)
                }
                .buttonStyle(.borderedProminent)

                Button(localization.localized("cancel")) {
                    session.cancel()
                }
                .foregroundColor(.secondary)
            }
        }
        .navigationTitle(localization.localized("android_tv_pairing_title"))
    }
}
#endif
