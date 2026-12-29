#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct LoginView: View {
    @Binding var isLoggedIn: Bool
    @State private var email: String = ""
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "tv.badge.wifi")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            Text("SmartClick Login")
                .font(.title.bold())
            Text("Sign in to sync your TVs and preferences")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            VStack(spacing: 16) {
                // Email login (placeholder)
                TextField("Email address", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)

                Button(action: {
                    alertMessage = LocalizationManager.shared.localized("not_supported")
                    showAlert = true
                }) {
                    Text("Sign in with Email")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }

                // Google login
                Button(action: {
                    alertMessage = LocalizationManager.shared.localized("not_supported")
                    showAlert = true
                }) {
                    HStack {
                        Image(systemName: "globe")
                        Text("Sign in with Google")
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(12)
                }

                // Apple login
                Button(action: {
                    alertMessage = LocalizationManager.shared.localized("not_supported")
                    showAlert = true
                }) {
                    HStack {
                        Image(systemName: "applelogo")
                        Text("Sign in with Apple")
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.black)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }

                // Guest login (WORKS!)
                Button(action: {
                    isLoggedIn = true
                }) {
                    Text("Continue as Guest")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
            }
            .padding(.horizontal)

            Spacer()
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text("Notice"), message: Text(alertMessage), dismissButton: .default(Text("OK")))
        }
    }
}
#endif
