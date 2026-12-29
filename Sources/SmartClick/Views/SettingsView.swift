#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AlertItem: Identifiable {
    let id = UUID()
    let message: String
}

struct SettingsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false
    @AppStorage("isLoggedIn") private var isLoggedIn: Bool = true
    @AppStorage("isPremium") private var isPremium: Bool = false
    @State private var showPaywall: Bool = false
    @State private var showAddTvSheet: Bool = false
    @State private var newTvName: String = ""
    @State private var newTvIp: String = ""
    @State private var newTvProtocol: String = "samsung"
    @State private var alertMessage: String? = nil

    @State private var savedDevices: [SavedTvDevice] = [
        SavedTvDevice(name: "Living Room Samsung", ipAddress: "192.168.1.50", protocolType: "samsung", isActive: true)
    ]

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Language")) {
                    Picker("App Language", selection: $localization.currentLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                }

                Section(header: HStack {
                    Text(localization.localized("saved_tvs"))
                    Spacer()
                    Button(action: {
                        if !isPremium && savedDevices.count >= 1 {
                            showPaywall = true
                        } else {
                            showAddTvSheet = true
                        }
                    }) {
                        Image(systemName: "plus.circle.fill")
                    }
                }) {
                    if savedDevices.isEmpty {
                        Text("No saved TVs. Tap + to add one.")
                            .foregroundColor(.secondary)
                    } else {
                        ForEach($savedDevices) { $device in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(device.name)
                                        .fontWeight(.semibold)
                                    Text("\(device.protocolType.uppercased()) · \(device.ipAddress)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                if !isPremium && device.isActive {
                                    Text("Connected")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.2))
                                        .foregroundColor(.green)
                                        .cornerRadius(4)
                                }
                                Button(action: {
                                    for i in 0..<savedDevices.count {
                                        savedDevices[i].isActive = (savedDevices[i].id == device.id)
                                    }
                                }) {
                                    Image(systemName: device.isActive ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(device.isActive ? .accentColor : .secondary)
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    if device.protocolType == "samsung" {
                                        KeychainHelper.shared.delete(key: "samsung_token")
                                        KeychainHelper.shared.delete(key: "samsung_cert_sha256")
                                    } else {
                                        KeychainHelper.shared.delete(key: "lg_client_key")
                                        KeychainHelper.shared.delete(key: "lg_cert_sha256")
                                    }
                                    savedDevices.removeAll { $0.id == device.id }
                                    if !savedDevices.isEmpty, savedDevices.allSatisfy({ !$0.isActive }) {
                                        savedDevices[0].isActive = true
                                    }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Section(header: Text("Diagnostics")) {
                    NavigationLink(destination: ConnectionLogsView()) {
                        Label("Connection Logs", systemImage: "list.bullet.rectangle")
                    }
                }

                if !isPremium {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Upgrade to Premium ⭐")
                                .font(.headline)
                            Text(localization.localized("premium_required"))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Button(action: { showPaywall = true }) {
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
                    }
                }

                Section(header: Text("Help & Support")) {
                    NavigationLink(destination: HowToConnectView()) {
                        Label("How to Connect", systemImage: "questionmark.circle")
                    }
                    NavigationLink(destination: FeedbackView()) {
                        Label("Feedback", systemImage: "bubble.left.and.bubble.right")
                    }
                    NavigationLink(destination: PrivacyPolicyView()) {
                        Label("Privacy Policy", systemImage: "lock.shield")
                    }
                    NavigationLink(destination: TermsView()) {
                        Label("Terms & Conditions", systemImage: "doc.text")
                    }
                }

                Section(header: Text("Account")) {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text("Guest User")
                                .fontWeight(.semibold)
                            Text(isPremium ? "Pro Member" : "Free Member")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    Button("Sign in with Apple", action: {
                        alertMessage = localization.localized("not_supported")
                    })
                    Button("Delete Account", role: .destructive, action: {
                        isLoggedIn = false
                    })
                }

                Section(header: Text("Appearance & Preferences")) {
                    Toggle(isOn: $isDarkMode) {
                        Label(isDarkMode ? "Galaxy Dark" : "Clean Light", systemImage: isDarkMode ? "moon.fill" : "sun.max.fill")
                    }
                    HStack {
                        Label("Haptic Feedback", systemImage: "iphone.radiowaves.left.and.right")
                        Spacer()
                        Text("SpringField")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle(localization.localized("settings"))
            .sheet(isPresented: $showPaywall) {
                PaywallView(isPremium: $isPremium)
            }
            .sheet(isPresented: $showAddTvSheet) {
                VStack(spacing: 20) {
                    Text("Add Smart TV")
                        .font(.title3.bold())
                    TextField("TV Name (e.g. Living Room TV)", text: $newTvName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                    TextField("IP Address (e.g. 192.168.1.50)", text: $newTvIp)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.decimalPad)
                        .padding(.horizontal)
                    Picker("Protocol", selection: $newTvProtocol) {
                        Text("Samsung Tizen").tag("samsung")
                        Text("LG webOS").tag("lg")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)

                    Button("Save TV") {
                        if !newTvName.isEmpty && !newTvIp.isEmpty {
                            let newDev = SavedTvDevice(name: newTvName, ipAddress: newTvIp, protocolType: newTvProtocol, isActive: savedDevices.isEmpty)
                            savedDevices.append(newDev)
                            newTvName = ""
                            newTvIp = ""
                            showAddTvSheet = false
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()

                    Button("Cancel") {
                        showAddTvSheet = false
                    }
                    .foregroundColor(.secondary)
                }
                .padding()
            }
            .alert(item: Binding<AlertItem?>(
                get: { alertMessage.map { AlertItem(message: $0) } },
                set: { _ in alertMessage = nil }
            )) { item in
                Alert(title: Text("Notice"), message: Text(item.message), dismissButton: .default(Text("OK")))
            }
        }
    }
}
#endif
