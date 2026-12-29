#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct HowToConnectView: View {
    @ObservedObject var localization = LocalizationManager.shared
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(localization.localized("instruction"))
                    .font(.title2.bold())
                Text("1. Make sure your iPhone and Smart TV are connected to the same Wi-Fi network.")
                Text("2. Enter your TV's local IP address (found in your TV's Network Settings) in SmartClick.")
                Text("3. Tap Connect and press 'Allow' on your TV screen when prompted.")
            }
            .padding()
        }
        .navigationTitle(localization.localized("instruction"))
    }
}

struct PrivacyPolicyView: View {
    @ObservedObject var localization = LocalizationManager.shared
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(localization.localized("privacy_policy"))
                    .font(.title2.bold())
                Text("SmartClick respects your privacy. We do not collect or store personal data, browsing history, or television viewing habits on external servers.")
                Text("All TV connection tokens and certificate fingerprints are securely stored locally in your device's Keychain.")
            }
            .padding()
        }
        .navigationTitle(localization.localized("privacy_policy"))
    }
}

struct TermsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(localization.localized("terms_and_conditions"))
                    .font(.title2.bold())
                Text("By using SmartClick, you agree to use the application responsibly for controlling compatible Smart TVs on your private local area network.")
            }
            .padding()
        }
        .navigationTitle(localization.localized("terms_and_conditions"))
    }
}

struct FeedbackView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @State private var feedbackText: String = ""
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""

    var body: some View {
        Form {
            Section(header: Text(localization.localized("feedback"))) {
                TextEditor(text: $feedbackText)
                    .frame(height: 120)
                Button(localization.localized("submit")) {
                    if feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        alertMessage = localization.localized("cannot_find_tvs_network")
                    } else {
                        alertMessage = localization.localized("support_channel_unavailable")
                    }
                    showAlert = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle(localization.localized("feedback"))
        .alert(isPresented: $showAlert) {
            Alert(title: Text(localization.localized("notice")), message: Text(alertMessage), dismissButton: .default(Text(localization.localized("ok_btn"))))
        }
    }
}
#endif
