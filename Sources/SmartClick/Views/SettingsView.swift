import SwiftUI

struct SettingsView: View {
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false
    @State private var isPremium: Bool = false

    var body: some View {
        NavigationView {
            List {
                // Banner Ad Placeholder in Settings as per Figma
                Section {
                    HStack {
                        Image(systemName: "megaphone.fill")
                            .foregroundColor(.accentColor)
                        Text("Ad Banner (Settings)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("Ad")
                            .font(.caption2)
                            .padding(4)
                            .background(Color.secondary.opacity(0.2))
                            .cornerRadius(4)
                    }
                }

                // Premium Upgrade section (hidden if premium)
                if !isPremium {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Upgrade to Premium ⭐")
                                .font(.headline)
                            Text("Unlimited devices, voice commands, no ads")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Button(action: { isPremium = true }) {
                                Text("Upgrade Now")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.orange)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                            .padding(.top, 4)
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Account Information
                Section(header: Text("Account Information")) {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text("Nguyen Chi Dan")
                                .fontWeight(.semibold)
                            Text(isPremium ? "Premium member" : "Free member")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("PRO")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(isPremium ? Color.orange : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(4)
                    }
                    Button("Sign in with Apple", action: {})
                    Button("Delete Account", role: .destructive, action: {})
                }

                // Appearance & Settings
                Section(header: Text("Appearance & Preferences")) {
                    Toggle(isOn: $isDarkMode) {
                        Label("Dark Mode", systemImage: "moon.fill")
                    }
                    HStack {
                        Label("App Language", systemImage: "globe")
                        Spacer()
                        Text("English")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Label("Haptic Feedback", systemImage: "iphone.radiowaves.left.and.right")
                        Spacer()
                        Text("SpringField")
                            .foregroundColor(.secondary)
                    }
                }

                // Legal & About
                Section(header: Text("About")) {
                    NavigationLink("Privacy Policy", destination: Text("Privacy Policy Content").padding())
                    NavigationLink("Terms & Conditions", destination: Text("Terms & Conditions Content").padding())
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("SmartClick v2.0.0 · © 2026")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
