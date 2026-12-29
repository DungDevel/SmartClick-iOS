#if canImport(SwiftUI)
import SwiftUI

struct HowToConnectView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("How to Connect Your TV")
                    .font(.title2.bold())
                Text("1. Make sure your iPhone and Smart TV are connected to the same Wi-Fi network.")
                Text("2. Enter your TV's local IP address (found in your TV's Network Settings) in SmartClick.")
                Text("3. Tap Connect and press 'Allow' on your TV screen when prompted.")
            }
            .padding()
        }
        .navigationTitle("How to Connect")
    }
}

struct PrivacyPolicyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Privacy Policy")
                    .font(.title2.bold())
                Text("SmartClick respects your privacy. We do not collect or store personal data, browsing history, or television viewing habits on external servers.")
                Text("All TV connection tokens and certificate fingerprints are securely stored locally in your device's Keychain.")
            }
            .padding()
        }
        .navigationTitle("Privacy Policy")
    }
}

struct TermsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Terms & Conditions")
                    .font(.title2.bold())
                Text("By using SmartClick, you agree to use the application responsibly for controlling compatible Smart TVs on your private local area network.")
            }
            .padding()
        }
        .navigationTitle("Terms & Conditions")
    }
}

struct FeedbackView: View {
    @State private var feedbackText: String = ""
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""

    var body: some View {
        Form {
            Section(header: Text("Send us your feedback")) {
                TextEditor(text: $feedbackText)
                    .frame(height: 120)
                Button("Submit Feedback") {
                    if feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        alertMessage = "Please enter some feedback before submitting."
                    } else {
                        // No server configured yet -> do NOT report success ("Đã gửi")
                        alertMessage = "Feedback submission requires a server connection. Currently offline, feedback cannot be sent."
                    }
                    showAlert = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .navigationTitle("Feedback")
        .alert(isPresented: $showAlert) {
            Alert(title: Text("Notice"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
    }
}
#endif
