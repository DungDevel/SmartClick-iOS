#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct LoginView: View {
    @ObservedObject var localization = LocalizationManager.shared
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
            Text(localization.localized("auth_sign_in_title"))
                .font(.title.bold())
            Text(localization.localized("auth_sign_in_optional_subtitle"))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            VStack(spacing: 16) {
                TextField(localization.localized("email"), text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)

                Button(action: {
                    alertMessage = localization.localized("not_supported")
                    showAlert = true
                }) {
                    Text(localization.localized("log_in"))
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.secondary.opacity(0.15))
                        .cornerRadius(12)
                }

                Button(action: {
                    alertMessage = localization.localized("not_supported")
                    showAlert = true
                }) {
                    HStack {
                        Image(systemName: "globe")
                        Text(localization.localized("continue_with_google"))
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.secondary.opacity(0.15))
                    .cornerRadius(12)
                }

                Button(action: {
                    alertMessage = localization.localized("not_supported")
                    showAlert = true
                }) {
                    HStack {
                        Image(systemName: "applelogo")
                        Text(localization.localized("sign_in"))
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.black)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }

                Button(action: {
                    isLoggedIn = true
                }) {
                    Text(localization.localized("auth_use_without_account"))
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
            Alert(title: Text(localization.localized("notice")), message: Text(alertMessage), dismissButton: .default(Text(localization.localized("ok_btn"))))
        }
    }
}
#endif
