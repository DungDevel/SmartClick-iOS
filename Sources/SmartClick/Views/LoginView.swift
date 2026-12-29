#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct LoginView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Binding var isLoggedIn: Bool

    enum AuthMode {
        case signIn, signUp, forgotPassword
    }

    @State private var mode: AuthMode = .signIn
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var showPassword: Bool = false
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 20)
                    Image(systemName: "tv.badge.wifi")
                        .font(.system(size: 64))
                        .foregroundColor(.accentColor)
                    Text(localization.localized("auth_sign_in_title"))
                        .font(.title.bold())
                        .foregroundColor(.primary)
                    Text(localization.localized("auth_sign_in_optional_subtitle"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    Picker("Auth Mode", selection: $mode) {
                        Text(localization.localized("mode_sign_in")).tag(AuthMode.signIn)
                        Text(localization.localized("mode_sign_up")).tag(AuthMode.signUp)
                        Text(localization.localized("mode_forgot_password")).tag(AuthMode.forgotPassword)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)

                    VStack(spacing: 16) {
                        TextField(localization.localized("email"), text: $email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.emailAddress)
                            .disableAutocorrection(true)
                            .autocapitalization(.none)

                        if mode != .forgotPassword {
                            HStack {
                                if showPassword {
                                    TextField(localization.localized("password"), text: $password)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .autocapitalization(.none)
                                } else {
                                    SecureField(localization.localized("password"), text: $password)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .autocapitalization(.none)
                                }
                                Button(action: { showPassword.toggle() }) {
                                    Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        Button(action: {
                            performAction()
                        }) {
                            Text(primaryButtonTitle)
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.secondary.opacity(0.15))
                                .foregroundColor(.primary)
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
                            .foregroundColor(.primary)
                            .cornerRadius(12)
                        }

                        Button(action: {
                            alertMessage = localization.localized("not_supported")
                            showAlert = true
                        }) {
                            HStack {
                                Image(systemName: "applelogo")
                                Text(localization.localized("continue_with_apple"))
                            }
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.primary)
                            .foregroundColor(Color(UIColor.systemBackground))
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

                    Spacer(minLength: 40)
                }
            }
            .navigationBarHidden(true)
            .alert(isPresented: $showAlert) {
                Alert(title: Text(localization.localized("notice")), message: Text(alertMessage), dismissButton: .default(Text(localization.localized("ok_btn"))))
            }
        }
    }

    private var primaryButtonTitle: String {
        switch mode {
        case .signIn: return localization.localized("log_in")
        case .signUp: return localization.localized("sign_up")
        case .forgotPassword: return localization.localized("send_reset_link")
        }
    }

    private func performAction() {
        if !AuthValidator.isValidEmail(email) {
            alertMessage = localization.localized("auth_invalid_email")
            showAlert = true
            return
        }

        if mode != .forgotPassword && !AuthValidator.isValidPassword(password) {
            alertMessage = localization.localized("auth_password_too_short")
            showAlert = true
            return
        }

        alertMessage = localization.localized("not_supported")
        showAlert = true
    }
}
#endif
